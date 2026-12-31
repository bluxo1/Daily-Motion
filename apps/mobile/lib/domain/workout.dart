import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../sync/transport_limits.dart';

typedef Json = Map<String, dynamic>;

const commandByteLimit = transportCommandLimit;
const _maxReps = 999;
const correctionReasonLimit = 240;

int? steppedReps(String text, int step) {
  final input = text.trim();
  final current = input.isEmpty ? 0 : int.tryParse(input, radix: 10);
  if (current == null || current < 0 || current > _maxReps) return null;
  final next = current + step;
  return next >= 0 && next <= _maxReps ? next : null;
}

String canonicalJson(Object? value) {
  Object? sort(Object? item) {
    if (item is Map) {
      final keys = item.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: sort(item[key])};
    }
    if (item is List) return item.map(sort).toList();
    return item;
  }

  return jsonEncode(sort(value));
}

Json copyJson(Json value) => jsonDecode(jsonEncode(value)) as Json;

/// DateTime.parse normalizes impossible dates; wire instants must not do so.
bool isUtcInstant(Object? value) {
  if (value is! String) return false;
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(\.\d{1,6})?Z$',
  ).firstMatch(value);
  final parsed = DateTime.tryParse(value);
  if (match == null || parsed == null || parsed.year == 0) return false;
  final parts = [
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
  ];
  return List.generate(
    6,
    (i) => int.parse(match.group(i + 1)!),
  ).asMap().entries.every((e) => e.value == parts[e.key]);
}

enum SetEntryField { load, reps, duration, distance, effort, reason }

class WorkoutValidation implements Exception {
  final String message;
  final SetEntryField? field;
  const WorkoutValidation(this.message, {this.field});
  @override
  String toString() => message;
}

void require(bool valid, String message, {SetEntryField? field}) {
  if (!valid) throw WorkoutValidation(message, field: field);
}

final _decimal = RegExp(r'^(0|[1-9]\d{0,6})(\.\d{1,6})?$');
final _loadScale = BigInt.from(1000000);
final _nonblankCorrectionReason = RegExp(transportNonblankReasonPattern);
const loadStepByUnit = {'kg': '2.5', 'lb': '5'};

/// Exact value of a validated wire decimal, in millionths of its original unit.
BigInt decimalMicroUnits(String value) {
  final parts = value.split('.');
  return BigInt.parse(parts.first) * _loadScale +
      BigInt.parse((parts.length == 1 ? '' : parts.last).padRight(6, '0'));
}

String? steppedLoad(String text, String unit, int direction) {
  final step = loadStepByUnit[unit];
  final input = text.trim().replaceAll(',', '.');
  if (step == null || (input.isNotEmpty && !_decimal.hasMatch(input))) {
    return null;
  }
  final current = input.isEmpty ? BigInt.zero : decimalMicroUnits(input);
  final next = current + decimalMicroUnits(step) * BigInt.from(direction);
  if (next.isNegative) return null;
  final whole = next ~/ _loadScale;
  final fraction = (next % _loadScale)
      .toString()
      .padLeft(6, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  final result = fraction.isEmpty ? '$whole' : '$whole.$fraction';
  return _decimal.hasMatch(result) ? result : null;
}

void _keys(
  Json value,
  Set<String> required, [
  Set<String> optional = const {},
]) {
  require(
    required.every(value.containsKey),
    'A required command field is missing.',
  );
  require(
    value.keys.every((key) => required.contains(key) || optional.contains(key)),
    'Unsupported command field.',
  );
}

void validateEnvelope(Json operation) {
  _keys(operation, {
    'mutation_id',
    'installation_id',
    'aggregate_type',
    'aggregate_id',
    'expected_revision',
    'command',
    'occurred_at',
    'recorded_at',
    'payload',
  });
  for (final key in ['mutation_id', 'installation_id', 'aggregate_id']) {
    require(
      operation[key] is String &&
          Uuid.isValidUUID(fromString: operation[key] as String),
      'Use stable UUID identifiers.',
    );
  }
  require(
    operation['aggregate_type'] == 'workout_session',
    'Unsupported aggregate.',
  );
  require(
    operation['expected_revision'] is int &&
        operation['expected_revision'] >= 0,
    'Invalid base revision.',
  );
  for (final key in ['occurred_at', 'recorded_at']) {
    require(isUtcInstant(operation[key]), 'Use UTC timestamps.');
  }
  final payload = operation['payload'] as Json;
  final command = operation['command'];
  if (isWorkoutCreation(command)) {
    _keys(
      payload,
      {
        'name',
        'timezone',
        'exercises',
        if (command == 'create_grouped_session') 'supersets',
      },
      {if (isMeasuredRoutineStart(command)) 'supersets'},
    );
    require(
      operation['expected_revision'] == 0,
      'Creates must expect revision zero.',
    );
    require(
      ['UTC', 'Asia/Kolkata', 'Asia/Calcutta'].contains(payload['timezone']),
      'This foundation supports UTC and India timezones.',
    );
  } else if (isWorkoutEditCommand(command) || command == 'set_supersets') {
    require(
      operation['expected_revision'] != 0,
      'Review the current workout revision.',
    );
    switch (command) {
      case 'set_supersets':
        _keys(payload, {'supersets'});
      case 'add_exercise':
      case 'add_measured_exercise':
        _keys(payload, {'exercise'});
      case 'add_set':
        _keys(payload, {'exercise_id', 'set'});
      case 'reorder_exercises':
        _keys(payload, {'exercise_ids'});
      case 'skip_exercise':
        _keys(payload, {'exercise_id'});
      case 'substitute_exercise':
      case 'substitute_measured_exercise':
        _keys(payload, {'exercise_id', 'exercise', 'reason'});
    }
  } else if (command == 'undo_recorded_set') {
    _keys(payload, {'session_exercise_id', 'set_id'});
    require(
      operation['expected_revision'] != 0,
      'Review the current workout revision.',
    );
  } else if (isObservationCommand(command)) {
    _keys(
      payload,
      {
        'session_exercise_id',
        'set_id',
        'execution_status',
        'actual',
        'completion_seq',
      },
      {'order_source', 'correction_reason'},
    );
    require(
      payload['completion_seq'] is int && payload['completion_seq'] > 0,
      'Invalid completion sequence.',
    );
    require(
      payload['order_source'] == null || payload['order_source'] == 'logged',
      'Unsupported order source.',
    );
    for (final key in ['session_exercise_id', 'set_id']) {
      require(
        payload[key] is String &&
            Uuid.isValidUUID(fromString: payload[key] as String),
        'Use stable child UUIDs.',
      );
    }
    if (isRecordCommand(command)) {
      require(
        payload['correction_reason'] == null,
        'Use a correction command to change history.',
      );
    }
  } else {
    _keys(payload, {});
  }
}

void validateLoad(Json load, String basis) {
  _keys(load, {'value', 'unit', 'basis'});
  require(
    load['value'] is String && _decimal.hasMatch(load['value']),
    'Enter a non-negative decimal load.',
    field: SetEntryField.load,
  );
  require(['kg', 'lb'].contains(load['unit']), 'Choose kg or lb.');
  require(load['basis'] == basis, 'Load must follow the exercise convention.');
}

void validateObservation(Json payload, Json exercise) {
  final status = payload['execution_status'];
  require(
    ['completed', 'partial', 'failed', 'skipped'].contains(status),
    'Choose a supported outcome.',
  );
  final actual = payload['actual'] as Json?;
  if (status == 'skipped') {
    require(actual == null, 'Skipped sets have no performed values.');
    return;
  }
  require(actual != null, 'Enter the actual performance.');
  final values = actual!;
  final kind = exercise['measurement_kind'];
  if (kind == 'duration' || kind == 'distance') {
    _keys(values, {'load'}, {'duration', 'distance', 'effort'});
    final duration = values['duration'] as Json?;
    final distance = values['distance'] as Json?;
    if (kind == 'duration') {
      require(distance == null, 'This exercise tracks duration.');
      require(
        duration != null,
        'Enter the actual duration.',
        field: SetEntryField.duration,
      );
    } else {
      require(
        distance != null,
        'Enter the actual distance.',
        field: SetEntryField.distance,
      );
    }
    if (duration != null) {
      final amount = canonicalMeasurement(duration, SetEntryField.duration);
      require(
        status == 'failed' || amount != '0',
        'Zero duration requires an explicit failed attempt.',
        field: SetEntryField.duration,
      );
    }
    if (distance != null) {
      final amount = canonicalMeasurement(distance, SetEntryField.distance);
      require(
        status == 'failed' || amount != '0',
        'Zero distance requires an explicit failed attempt.',
        field: SetEntryField.distance,
      );
    }
  } else {
    _keys(values, {'load', 'reps', 'rep_convention'}, {'effort'});
    final reps = values['reps'];
    require(
      reps is int && reps >= 0 && reps <= _maxReps,
      'Enter whole reps from 0 to 999.',
      field: SetEntryField.reps,
    );
    require(
      status == 'failed' || reps > 0,
      'Zero reps requires an explicit failed attempt.',
      field: SetEntryField.reps,
    );
    require(
      values['rep_convention'] == exercise['rep_convention'],
      'Reps must follow the exercise convention.',
    );
  }
  final load = values['load'] as Json?;
  if (exercise['loading_basis'] == 'bodyweight_only') {
    require(load == null, 'Bodyweight-only work has no external load.');
  } else {
    require(load != null, 'Enter the actual load.');
    validateLoad(load!, exercise['loading_basis'] as String);
  }
  final effort = values['effort'] as Json?;
  if (effort != null) {
    _keys(effort, {'scale', 'value'}, {'source'});
    require(
      effort['value'] is String && _decimal.hasMatch(effort['value']),
      'Enter a valid effort.',
      field: SetEntryField.effort,
    );
    final value = double.parse(effort['value'] as String);
    require(
      effort['source'] == 'self_reported',
      'Effort must be self-reported.',
    );
    require(
      (effort['scale'] == 'rir' &&
              value >= 0 &&
              value <= 10 &&
              value == value.roundToDouble()) ||
          (effort['scale'] == 'rpe' &&
              value >= 1 &&
              value <= 10 &&
              value * 2 == (value * 2).roundToDouble()),
      'RIR uses whole values 0–10; RPE uses half steps 1–10.',
      field: SetEntryField.effort,
    );
  }
}

/// Converts the original decimal exactly using an integer factor.
String canonicalMeasurement(Json measurement, SetEntryField field) {
  _keys(measurement, {'value', 'unit'});
  final duration = field == SetEntryField.duration;
  final value = measurement['value'];
  final scale = duration
      ? const {'s': 1, 'min': 60}[measurement['unit']]
      : const {'m': 1, 'km': 1000}[measurement['unit']];
  require(
    value is String && _decimal.hasMatch(value) && scale != null,
    duration
        ? 'Enter a valid duration in seconds or minutes.'
        : 'Enter a valid distance in metres or kilometres.',
    field: field,
  );
  final parts = (value as String).split('.');
  final fraction = parts.length == 2 ? parts.last.length : 0;
  final plain = (BigInt.parse(parts.join()) * BigInt.from(scale!))
      .toString()
      .padLeft(fraction + 1, '0');
  if (fraction == 0) return plain;
  final split = plain.length - fraction;
  final tail = plain.substring(split).replaceFirst(RegExp(r'0+$'), '');
  return tail.isEmpty
      ? plain.substring(0, split)
      : '${plain.substring(0, split)}.$tail';
}

bool isRecordCommand(Object? command) =>
    command == 'record_set' || command == 'record_measurement';
bool isObservationCommand(Object? command) =>
    isRecordCommand(command) ||
    command == 'correct_set' ||
    command == 'correct_measurement';
bool isMeasurementCommand(Object? command) => const {
  'add_measured_exercise',
  'substitute_measured_exercise',
  'record_measurement',
  'correct_measurement',
}.contains(command);

void validateCorrectionReason(Object? reason) =>
    _validateWorkoutReason(reason, 'correction');

void validateSubstitutionReason(Object? reason) =>
    _validateWorkoutReason(reason, 'substitution');

void _validateWorkoutReason(Object? reason, String action) {
  if (reason is! String || !_nonblankCorrectionReason.hasMatch(reason)) {
    throw WorkoutValidation(
      action == 'correction'
          ? 'Give a correction reason.'
          : 'Give a reason for the $action.',
      field: SetEntryField.reason,
    );
  }
  require(
    reason.runes.length <= correctionReasonLimit,
    'Use $correctionReasonLimit characters or fewer for the $action reason.',
    field: SetEntryField.reason,
  );
}

void _validateExercise(
  Json exercise,
  Set<String> ids, {
  bool measuredTargets = false,
}) {
  _keys(
    exercise,
    {
      'session_exercise_id',
      'variant_id',
      'name',
      'loading_basis',
      'rep_convention',
      'sets',
    },
    {'side', 'measurement_kind'},
  );
  require(
    Uuid.isValidUUID(fromString: exercise['session_exercise_id'] as String) &&
        Uuid.isValidUUID(fromString: exercise['variant_id'] as String),
    'Use stable exercise UUIDs.',
  );
  require(
    exercise['name'] is String &&
        exercise['name'].isNotEmpty &&
        (exercise['name'] as String).runes.length <= 120,
    'Name the exercise.',
  );
  require(
    [
      'total_external',
      'per_implement',
      'machine_stack',
      'added_bodyweight',
      'assistance',
      'bodyweight_only',
    ].contains(exercise['loading_basis']),
    'Unsupported loading convention.',
  );
  require(
    [
      'bilateral',
      'per_side',
      'alternating_total',
    ].contains(exercise['rep_convention']),
    'Unsupported rep convention.',
  );
  require(
    exercise['side'] == null ||
        ['left', 'right', 'both', 'unspecified'].contains(exercise['side']),
    'Unsupported side.',
  );
  require(
    ids.add(exercise['session_exercise_id'] as String),
    'Child IDs must be distinct.',
  );
  final sets = exercise['sets'] as List;
  require(
    sets.isNotEmpty && sets.length <= 100,
    'Use 1–100 sets per exercise.',
  );
  for (final item in sets.cast<Json>()) {
    _validatePlannedSet(
      item,
      ids,
      exercise['loading_basis'] as String,
      allowTargets: measuredTargets,
    );
    if (measuredTargets) {
      validatePlannedMeasurement(
        item['planned'] as Json,
        exercise['measurement_kind'],
        required: exercise['measurement_kind'] != null,
      );
    }
  }
}

void _validatePlannedSet(
  Json item,
  Set<String> ids,
  String loadingBasis, {
  bool allowTargets = false,
}) {
  _keys(item, {'set_id', 'set_class', 'set_purpose', 'planned'});
  require(
    Uuid.isValidUUID(fromString: item['set_id'] as String),
    'Use a stable set UUID.',
  );
  require(ids.add(item['set_id'] as String), 'Child IDs must be distinct.');
  require(
    ['warmup', 'working'].contains(item['set_class']),
    'Choose a set class.',
  );
  require(
    ['regular', 'top', 'backoff'].contains(item['set_purpose']),
    'Choose a set purpose.',
  );
  final planned = item['planned'] as Json;
  _keys(
    planned,
    {'rest_seconds'},
    {
      'reps',
      'load',
      if (allowTargets) ...['duration', 'distance'],
    },
  );
  if (planned['load'] != null) {
    validateLoad(planned['load'] as Json, loadingBasis);
  }
  final reps = planned['reps'];
  require(
    reps == null || (reps is int && reps > 0 && reps <= _maxReps),
    'Planned reps must be positive.',
  );
  final rest = planned['rest_seconds'];
  require(
    rest is int && rest >= 0 && rest <= 3600,
    'Rest target must be 0–3600 seconds.',
  );
}

void validatePlannedMeasurement(
  Json planned,
  Object? kind, {
  bool required = false,
}) {
  for (final field in [SetEntryField.duration, SetEntryField.distance]) {
    final target = planned[field.name];
    if (target != null) {
      require(
        target is Json && kind == field.name,
        'Choose a target that matches the exercise measurement.',
      );
      require(
        canonicalMeasurement(target as Json, field) != '0',
        'Measured targets must be positive.',
        field: field,
      );
    } else if (required && kind == field.name) {
      throw WorkoutValidation('Enter the planned ${field.name}.', field: field);
    }
  }
  require(
    kind == null || planned['reps'] == null,
    'A measured set has no planned repetitions.',
  );
}

bool isMeasuredRoutineStart(Object? command) =>
    command == 'create_measured_session';

bool workoutHasMeasuredTargets(Json workout) {
  final exercises = workout['exercises'];
  if (exercises is! List) return false;
  for (final exercise in exercises.whereType<Json>()) {
    final sets = exercise['sets'];
    if (sets is! List) continue;
    for (final set in sets.whereType<Json>()) {
      final planned = set['planned'];
      if (planned is Json &&
          (planned['duration'] != null || planned['distance'] != null)) {
        return true;
      }
    }
  }
  return false;
}

bool isWorkoutEditCommand(Object? command) => const {
  'create_empty_session',
  'add_exercise',
  'add_measured_exercise',
  'substitute_measured_exercise',
  'add_set',
  'reorder_exercises',
  'skip_exercise',
  'substitute_exercise',
}.contains(command);

bool isV7WorkoutCommand(Object? command) =>
    command == 'create_grouped_session' ||
    command == 'set_supersets' ||
    command == 'undo_recorded_set';

bool isWorkoutCreation(Object? command) =>
    command == 'create_session' ||
    command == 'create_empty_session' ||
    command == 'create_grouped_session' ||
    isMeasuredRoutineStart(command);

List<Json> workoutSupersets(Json state) =>
    (state['supersets'] as List? ?? const []).cast<Json>();

void validateSupersets(Object? groups, Iterable<Json> exercises) {
  require(groups is List && groups.length <= 25, 'Use up to 25 supersets.');
  final available = exercises.map((e) => e['session_exercise_id']).toSet();
  final used = <Object?>{};
  for (final group in groups as List) {
    require(group is Json, 'Review the superset membership.');
    _keys(group as Json, {'exercise_ids', 'rest_seconds'});
    final members = group['exercise_ids'];
    final rest = group['rest_seconds'];
    require(
      members is List &&
          members.length >= 2 &&
          members.length <= 50 &&
          members.every((id) => available.contains(id) && used.add(id)),
      'Each superset needs at least two distinct exercises from this workout.',
    );
    require(
      rest is int && rest >= 0 && rest <= 3600,
      'Use 0 to 3600 seconds of group rest.',
    );
  }
}

/// The next planned unrecorded set follows the group order within each round.
({int round, Json exercise, Json item})? nextSupersetSet(
  Json group,
  List<Json> exercises,
) {
  final byId = {for (final e in exercises) e['session_exercise_id']: e};
  for (var round = 0; round < 100; round++) {
    for (final id in group['exercise_ids'] as List) {
      final exercise = byId[id]!;
      final sets = (exercise['sets'] as List).cast<Json>();
      if (exercise['skipped'] != true &&
          round < sets.length &&
          sets[round]['observation'] == null) {
        return (round: round + 1, exercise: exercise, item: sets[round]);
      }
    }
  }
  return null;
}

/// Null means there is no new timer for this completion.
int? restAfterRecord(Json state, Json payload) {
  if (payload['execution_status'] == 'skipped') return null;
  final exercised = payload['session_exercise_id'];
  final recorded = payload['set_id'];
  final byId = {
    for (final exercise in (state['exercises'] as List).cast<Json>())
      exercise['session_exercise_id']: exercise,
  };
  final items = (byId[exercised]!['sets'] as List).cast<Json>();
  final ordinal = items.indexWhere((s) => s['set_id'] == recorded);
  final group = workoutSupersets(state)
      .where((g) => (g['exercise_ids'] as List).contains(exercised))
      .firstOrNull;
  if (group == null) return items[ordinal]['planned']['rest_seconds'] as int;
  final members = group['exercise_ids'] as List;
  if (members.last != exercised) return null;
  for (final id in members) {
    final sets = byId[id]!['sets'] as List;
    if (ordinal >= sets.length) return null;
    final observed = sets[ordinal]['observation'] as Json?;
    if (observed == null || observed['execution_status'] == 'skipped') {
      return null;
    }
  }
  final seconds = group['rest_seconds'] as int;
  return seconds == 0 ? null : seconds;
}

/// Reduce a validated operation without mutating its input or prior projection.
Json? applyOperation(Json? previous, Json op, {int? revision}) {
  final command = op['command'];
  final payload = op['payload'] as Json;
  final id = op['aggregate_id'];
  Json state;
  if (isWorkoutCreation(command)) {
    require(previous == null, 'This workout already exists.');
    require(
      payload['name'] is String &&
          (payload['name'] as String).isNotEmpty &&
          (payload['name'] as String).runes.length <= 120,
      'Name the workout (up to 120 characters).',
    );
    final exercises = payload['exercises'] as List;
    require(
      command == 'create_empty_session'
          ? exercises.isEmpty
          : exercises.isNotEmpty && exercises.length <= 50,
      'An empty start has no exercises. A planned start requires 1 to 50.',
    );
    final ids = <String>{id as String};
    final measuredTargets = isMeasuredRoutineStart(command);
    for (final raw in exercises) {
      _validateExercise(raw as Json, ids, measuredTargets: measuredTargets);
    }
    if (measuredTargets) {
      require(
        workoutHasMeasurements(payload),
        'Add a measured exercise before starting.',
      );
    }
    if (command == 'create_grouped_session' ||
        (measuredTargets && payload.containsKey('supersets'))) {
      validateSupersets(payload['supersets'], exercises.cast<Json>());
      require(
        workoutSupersets(payload).isNotEmpty,
        'Add a superset before starting.',
      );
    }
    state = {
      ...copyJson(payload),
      'aggregate_id': id,
      'revision': revision ?? 0,
      'status': 'active',
      'started_at': op['occurred_at'],
      'ended_at': null,
    };
    for (final exercise in state['exercises'] as List) {
      for (final item in exercise['sets'] as List) {
        item['observation'] = null;
      }
    }
  } else {
    require(
      previous != null && previous['aggregate_id'] == id,
      'Workout not found.',
    );
    state = copyJson(previous!);
    if (command == 'delete_session') return null;
    if (command == 'set_supersets') {
      require(
        state['status'] == 'active',
        'Only active workouts can be edited.',
      );
      validateSupersets(
        payload['supersets'],
        (state['exercises'] as List).cast<Json>(),
      );
      state.remove('supersets');
      if (workoutSupersets(payload).isNotEmpty) {
        state['supersets'] = copyJson(payload)['supersets'];
      }
    } else if (isWorkoutEditCommand(command)) {
      _applyWorkoutEdit(state, command as String, payload);
    } else if (isObservationCommand(command) ||
        command == 'undo_recorded_set') {
      final exercises = (state['exercises'] as List).cast<Json>();
      final matches = exercises
          .where(
            (e) => e['session_exercise_id'] == payload['session_exercise_id'],
          )
          .toList();
      require(matches.length == 1, 'Exercise not found.');
      final exercise = matches.single;
      final sets = (exercise['sets'] as List).cast<Json>();
      final matchingSets = sets
          .where((s) => s['set_id'] == payload['set_id'])
          .toList();
      require(matchingSets.length == 1, 'Set not found.');
      final item = matchingSets.single;
      final original = item['observation'] as Json?;
      if (command == 'undo_recorded_set') {
        require(original != null, 'Only recorded sets can be undone.');
        require(
          state['status'] != 'completed' ||
              allSets(state)
                  .any((other) => other != item && isAttemptedSet(other)),
          'A completed workout must keep at least one attempted set.',
        );
        item['observation'] = null;
        if (revision != null) state['revision'] = revision;
        return state;
      }
      require(
        (exercise['measurement_kind'] != null) == isMeasurementCommand(command),
        'Use the exercise measurement type.',
      );
      validateObservation(payload, exercise);
      if (isRecordCommand(command)) {
        require(
          state['status'] == 'active' &&
              exercise['skipped'] != true &&
              original == null,
          'This set is already recorded or the workout has finished.',
        );
        require(
          payload['completion_seq'] == completionSequence(state) + 1,
          'Completion sequence must advance once.',
        );
      } else {
        require(original != null, 'Only recorded sets can be corrected.');
        validateCorrectionReason(payload['correction_reason']);
        require(
          payload['completion_seq'] == original!['completion_seq'],
          'Corrections preserve logged order.',
        );
      }
      item['observation'] = {
        ...copyJson(payload),
        'occurred_at': op['occurred_at'],
        'recorded_at': op['recorded_at'],
      };
    } else if (command == 'complete_session' || command == 'abandon_session') {
      require(
        state['status'] == 'active',
        'This workout has already finished.',
      );
      if (command == 'complete_session') {
        require(
          allSets(state).any(isAttemptedSet),
          'Record an attempted set before finishing.',
        );
      }
      state['status'] = command == 'complete_session'
          ? 'completed'
          : 'abandoned';
      state['ended_at'] = op['occurred_at'];
    } else {
      throw const WorkoutValidation('Unsupported command.');
    }
    if (revision != null) state['revision'] = revision;
  }
  return state;
}

void _applyWorkoutEdit(Json state, String command, Json payload) {
  require(state['status'] == 'active', 'Only active workouts can be edited.');
  final exercises = (state['exercises'] as List).cast<Json>();
  final indexed = {
    for (final item in exercises) item['session_exercise_id'] as String: item,
  };
  if (command == 'reorder_exercises') {
    final order = (payload['exercise_ids'] as List).cast<String>();
    require(
      order.length >= 2 &&
          order.length == exercises.length &&
          order.toSet().length == order.length &&
          order.every(indexed.containsKey),
      'Review the exercise order and try again.',
    );
    state['exercises'] = [for (final id in order) indexed[id]!];
    return;
  }
  final ids = {
    state['aggregate_id'] as String,
    ...indexed.keys,
    ...allSets(state).map((set) => set['set_id'] as String),
  };
  if (command == 'add_set') {
    final exercise = indexed[payload['exercise_id']];
    require(
      exercise != null && exercise['skipped'] != true,
      'Exercise is unavailable.',
    );
    final sets = (exercise!['sets'] as List).cast<Json>();
    require(sets.length < 100, 'Use at most 100 sets per exercise.');
    final added = copyJson(payload['set'] as Json);
    _validatePlannedSet(added, ids, exercise['loading_basis'] as String);
    sets.add({...added, 'observation': null});
    return;
  }
  Json? original;
  if (command != 'add_exercise' && command != 'add_measured_exercise') {
    original = indexed[payload['exercise_id']];
    require(
      original != null && original['skipped'] != true,
      'Exercise is unavailable.',
    );
    original!['skipped'] = true;
    if (command == 'skip_exercise') return;
    validateSubstitutionReason(payload['reason']);
  }
  require(exercises.length < 50, 'Use at most 50 exercises in one workout.');
  final added = copyJson(payload['exercise'] as Json);
  _validateExercise(added, ids);
  for (final set in added['sets'] as List) {
    set['observation'] = null;
  }
  if (original == null) {
    exercises.add(added);
  } else {
    added['replaces_exercise_id'] = original['session_exercise_id'];
    added['substitution_reason'] = payload['reason'];
    exercises.insert(exercises.indexOf(original) + 1, added);
    for (final group in workoutSupersets(state)) {
      final members = group['exercise_ids'] as List;
      final index = members.indexOf(original['session_exercise_id']);
      if (index >= 0) members[index] = added['session_exercise_id'];
    }
  }
}

bool workoutHasMeasurements(Json workout) => (workout['exercises'] as List).any(
  (exercise) => exercise['measurement_kind'] != null,
);

Iterable<Json> allSets(Json state) sync* {
  for (final exercise in state['exercises'] as List) {
    yield* (exercise['sets'] as List).cast<Json>();
  }
}

bool isAttemptedSet(Json set) =>
    set['observation'] != null &&
    set['observation']['execution_status'] != 'skipped';

int completionSequence(Json state) => allSets(state).fold(0, (value, s) {
  final next = (s['observation'] as Json?)?['completion_seq'] as int? ?? 0;
  return next > value ? next : value;
});

/// Fixed-point conversion preserves the original input; no rounded display round trip.
String canonicalKilograms(String value, String unit) {
  require(
    _decimal.hasMatch(value) && ['kg', 'lb'].contains(unit),
    'Invalid mass.',
  );
  if (unit == 'kg') return value;
  final parts = value.split('.');
  final places = parts.length == 2 ? parts[1].length : 0;
  final integer = BigInt.parse(parts.join());
  final converted = integer * BigInt.from(45359237);
  final scale = places + 8;
  final digits = converted.toString().padLeft(scale + 1, '0');
  final decimal =
      '${digits.substring(0, digits.length - scale)}.${digits.substring(digits.length - scale)}';
  return decimal
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}
