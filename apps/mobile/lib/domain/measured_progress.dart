import 'exercise_history.dart';
import 'workout.dart';

enum MeasuredMetric { load, repetitions, duration, distance }

typedef Measurement = ({String value, String unit});

/// Unit of the primary measurement and exact original load, if applicable.
typedef MeasurementSeries = ({String unit, String? loadUnit, BigInt? load});

/// Original decimal/unit, with a finite approximate coordinate for painting.
/// The coordinate is never written back or used as a performance achievement.
class MeasuredLoad {
  final String original;
  final String unit;
  final double coordinate;
  const MeasuredLoad(this.original, this.unit, this.coordinate);
}

class MeasuredPoint {
  final ExerciseKey identity;
  final String workoutId;
  final String exerciseId;
  final String setId;
  final String workoutName;
  final String exerciseName;
  final DateTime startedAt;
  final int exerciseOrdinal;
  final int setOrdinal;
  final String setClass;
  final String purpose;
  final String status;
  final int? repetitions;
  final MeasuredLoad? load;
  final Measurement? duration;
  final Measurement? distance;
  final String? correctionReason;
  final bool conflict;
  final int? sourceRevision;
  final int? localSequence;

  const MeasuredPoint({
    required this.identity,
    required this.workoutId,
    required this.exerciseId,
    required this.setId,
    required this.workoutName,
    required this.exerciseName,
    required this.startedAt,
    required this.exerciseOrdinal,
    required this.setOrdinal,
    required this.setClass,
    required this.purpose,
    required this.status,
    required this.repetitions,
    required this.load,
    this.duration,
    this.distance,
    required this.correctionReason,
    required this.conflict,
    this.sourceRevision,
    this.localSequence,
  });

  (String, String, String) get source => (workoutId, exerciseId, setId);
  String originalValue(MeasuredMetric metric) => switch (metric) {
    MeasuredMetric.load => load!.original,
    MeasuredMetric.repetitions => repetitions.toString(),
    MeasuredMetric.duration => duration!.value,
    MeasuredMetric.distance => distance!.value,
  };
  double coordinate(MeasuredMetric metric) => switch (metric) {
    MeasuredMetric.load => load!.coordinate,
    MeasuredMetric.repetitions => repetitions!.toDouble(),
    _ => double.parse(originalValue(metric)),
  };
}

/// Rebuildable, detached measurements of one existing comparison identity.
/// Lists use workout start / stable workout ID / prescription instance/set order.
class MeasuredProgress {
  final ExerciseKey identity;
  final String name;
  final List<MeasuredPoint> repetitions;
  final Map<String, List<MeasuredPoint>> loads;
  final int unsupported;
  final MeasuredMetric? primaryMetric;
  late final Map<MeasurementSeries, List<MeasuredPoint>> measurements;
  late final List<MeasuredRecord> measurementRecords;
  late final MeasuredRecords records;
  MeasuredProgress(
    this.identity,
    Iterable<MeasuredPoint> points,
    this.unsupported, {
    this.name = '',
  }) : primaryMetric = switch (identity.measurementKind) {
         'duration' => MeasuredMetric.duration,
         'distance' => MeasuredMetric.distance,
         _ => null,
       },
       repetitions = List.unmodifiable(
         points.where((p) => p.repetitions != null),
       ),
       loads = Map.unmodifiable({
         for (final unit in ['kg', 'lb'])
           if (points.any((p) => p.repetitions != null && p.load?.unit == unit))
             unit: List<MeasuredPoint>.unmodifiable(
               points.where(
                 (p) => p.repetitions != null && p.load?.unit == unit,
               ),
             ),
       }) {
    // Eagerly derive alongside the selected history, including in its existing
    // native worker. Rendering does not scan a large history or persist scores.
    records = _buildMeasuredRecords(identity, repetitions);
    final metric = primaryMetric;
    if (metric == null) {
      measurements = const {};
      measurementRecords = const [];
      return;
    }
    final groups = <MeasurementSeries, List<MeasuredPoint>>{};
    final best = <MeasurementSeries, MeasuredRecord>{};
    final maxima = <MeasurementSeries, BigInt>{};
    for (final point in points) {
      final measurement = metric == MeasuredMetric.duration
          ? point.duration!
          : point.distance!;
      final load = point.load;
      final key = (
        unit: measurement.unit,
        loadUnit: load?.unit,
        load: load == null ? null : decimalMicroUnits(load.original),
      );
      groups.putIfAbsent(key, () => []).add(point);
      final value = decimalMicroUnits(measurement.value);
      final maximum = maxima[key];
      if (maximum == null || value > maximum) {
        maxima[key] = value;
        best[key] = MeasuredRecord(point);
      } else if (value == maximum) {
        final previous = best[key]!;
        best[key] = MeasuredRecord(previous.source, previous.ties + 1);
      }
    }
    measurements = Map.unmodifiable({
      for (final entry in groups.entries)
        entry.key: List<MeasuredPoint>.unmodifiable(entry.value),
    });
    measurementRecords = List.unmodifiable(best.values);
  }

  List<MeasuredPoint> series(
    MeasuredMetric metric,
    String? unit, {
    MeasurementSeries? comparison,
  }) => switch (metric) {
    MeasuredMetric.repetitions => repetitions,
    MeasuredMetric.load => loads[unit] ?? const [],
    _ =>
      metric == primaryMetric ? measurements[comparison] ?? const [] : const [],
  };

  MeasuredWindow window(
    MeasuredMetric metric, {
    String? unit,
    MeasurementSeries? comparison,
    int page = 0,
    int size = 80,
  }) {
    if (size < 1 || size > 80) throw ArgumentError.value(size, 'size');
    final all = series(metric, unit, comparison: comparison);
    final pages = (all.length / size).ceil();
    final selectedPage = pages == 0 ? 0 : page.clamp(0, pages - 1);
    final end = (all.length - selectedPage * size).clamp(0, all.length);
    final start = (end - size).clamp(0, end);
    return MeasuredWindow(
      metric,
      List.unmodifiable(all.sublist(start, end)),
      start,
      end,
      all.length,
      selectedPage,
      pages,
    );
  }
}

/// One effective source observation and the number of equally supporting sets.
/// Equal values retain the earliest source in the model's deterministic order.
class MeasuredRecord {
  final MeasuredPoint source;
  final int ties;
  const MeasuredRecord(this.source, [this.ties = 1]);
}

/// Current saved observations, not estimated strength or cloud acknowledgements.
class MeasuredRecords {
  static const calculationVersion = 'measured-records-v1';
  final Map<String, MeasuredRecord> highestLoads;
  final Map<String, List<MeasuredRecord>> repetitionsAtLoad;
  final MeasuredRecord? bodyweightRepetitions;
  MeasuredRecords._(
    Map<String, MeasuredRecord> loads,
    Map<String, List<MeasuredRecord>> reps,
    this.bodyweightRepetitions,
  ) : highestLoads = Map.unmodifiable(loads),
      repetitionsAtLoad = Map.unmodifiable({
        for (final entry in reps.entries)
          entry.key: List<MeasuredRecord>.unmodifiable(entry.value),
      });
}

MeasuredRecords _buildMeasuredRecords(
  ExerciseKey identity,
  List<MeasuredPoint> points,
) {
  final loads = <String, MeasuredRecord>{};
  final groups = <String, Map<BigInt, MeasuredRecord>>{};
  MeasuredRecord? bodyweight;
  MeasuredRecord bestReps(MeasuredRecord? previous, MeasuredPoint next) {
    if (previous == null || next.repetitions! > previous.source.repetitions!) {
      return MeasuredRecord(next);
    }
    return next.repetitions == previous.source.repetitions
        ? MeasuredRecord(previous.source, previous.ties + 1)
        : previous;
  }

  final external = [
    'total_external',
    'per_implement',
    'machine_stack',
    'added_bodyweight',
  ].contains(identity.basis);
  for (final point in points) {
    if (identity.basis == 'bodyweight_only') {
      if (point.load == null) bodyweight = bestReps(bodyweight, point);
      continue;
    }
    final load = point.load;
    if (load == null || !['kg', 'lb'].contains(load.unit)) continue;
    final value = decimalMicroUnits(load.original);
    final unitGroups = groups.putIfAbsent(load.unit, () => {});
    unitGroups[value] = bestReps(unitGroups[value], point);
    if (!external || value <= BigInt.zero) continue;
    final previous = loads[load.unit];
    final comparison = previous == null
        ? 1
        : value.compareTo(decimalMicroUnits(previous.source.load!.original));
    if (comparison > 0) {
      loads[load.unit] = MeasuredRecord(point);
    } else if (comparison == 0) {
      loads[load.unit] = MeasuredRecord(previous!.source, previous.ties + 1);
    }
  }
  return MeasuredRecords._(loads, {
    for (final unit in ['kg', 'lb'])
      if (groups.containsKey(unit))
        unit: [
          for (final value
              in groups[unit]!.keys.toList()..sort((a, b) => b.compareTo(a)))
            groups[unit]![value]!,
        ],
  }, bodyweight);
}

class MeasuredWindow {
  final MeasuredMetric metric;
  final List<MeasuredPoint> points;
  final int start;
  final int end;
  final int total;
  final int page;
  final int pages;
  const MeasuredWindow(
    this.metric,
    this.points,
    this.start,
    this.end,
    this.total,
    this.page,
    this.pages,
  );

  /// Equal dates/values occupy equal coordinates; never jitter or interpolate.
  List<({double x, double y})> get coordinates {
    if (points.isEmpty) return const [];
    var low = points.first.coordinate(metric);
    var high = low;
    for (final point in points) {
      final value = point.coordinate(metric);
      if (value < low) low = value;
      if (value > high) high = value;
    }
    final span = points.last.startedAt
        .difference(points.first.startedAt)
        .inMicroseconds;
    return [
      for (final point in points)
        (
          x: span == 0
              ? 0.5
              : point.startedAt
                        .difference(points.first.startedAt)
                        .inMicroseconds /
                    span,
          y: high == low
              ? 0.5
              : (point.coordinate(metric) - low) / (high - low),
        ),
    ];
  }
}

MeasuredProgress buildMeasuredProgress(ExerciseHistory history) {
  final points = <MeasuredPoint>[];
  var unsupported = 0;
  final key = history.key;
  if (![
        'total_external',
        'per_implement',
        'machine_stack',
        'added_bodyweight',
        'assistance',
        'bodyweight_only',
      ].contains(key.basis) ||
      !['bilateral', 'per_side', 'alternating_total'].contains(key.reps) ||
      !['left', 'right', 'both', 'unspecified'].contains(key.side) ||
      ![null, 'duration', 'distance'].contains(key.measurementKind) ||
      key.variant.isEmpty) {
    return MeasuredProgress(
      key,
      const [],
      history.visits.fold(0, (n, v) => n + v.completedWorking.length),
      name: history.name,
    );
  }
  for (final visit in history.visits) {
    if (visit.workout['status'] != 'completed') continue;
    for (final occurrence in visit.occurrences) {
      if (exerciseKey(occurrence.exercise) != history.key) continue;
      for (final (ordinal, set) in occurrence.sets.indexed) {
        if (set['set_class'] != 'working' ||
            set['observation']?['execution_status'] != 'completed') {
          continue;
        }
        final observation = set['observation'] as Json;
        final actual = observation['actual'];
        if (actual is! Json ||
            !isUtcInstant(visit.workout['started_at']) ||
            visit.workout['aggregate_id'] is! String ||
            occurrence.exercise['session_exercise_id'] is! String ||
            set['set_id'] is! String) {
          unsupported++;
          continue;
        }
        final reps = actual['reps'];
        if (key.measurementKind == null &&
            (reps is! int ||
                reps < 1 ||
                reps > 999 ||
                actual['rep_convention'] != key.reps)) {
          unsupported++;
          continue;
        }
        if (key.measurementKind != null) {
          if ([
            'load',
            'duration',
            'distance',
            'effort',
          ].any((field) => actual[field] != null && actual[field] is! Json)) {
            unsupported++;
            continue;
          }
          try {
            validateObservation(observation, occurrence.exercise);
          } on WorkoutValidation {
            unsupported++;
            continue;
          }
        }
        Measurement? measurement(String field) {
          final quantity = actual[field] as Json?;
          return quantity == null
              ? null
              : (
                  value: quantity['value'] as String,
                  unit: quantity['unit'] as String,
                );
        }

        MeasuredLoad? load;
        final raw = actual['load'];
        if (raw != null) {
          if (raw is! Json || history.key.basis == 'bodyweight_only') {
            unsupported++;
            continue;
          }
          try {
            validateLoad(raw, history.key.basis);
            final numeric = double.tryParse(raw['value'] as String);
            if (numeric == null || !numeric.isFinite) {
              unsupported++;
              continue;
            }
            load = MeasuredLoad(
              raw['value'] as String,
              raw['unit'] as String,
              numeric,
            );
          } on WorkoutValidation {
            unsupported++;
            continue;
          }
        }
        points.add(
          MeasuredPoint(
            identity: history.key,
            workoutId: visit.workout['aggregate_id'] as String,
            exerciseId: occurrence.exercise['session_exercise_id'] as String,
            setId: set['set_id'] as String,
            workoutName: visit.workout['name'] as String,
            exerciseName: occurrence.exercise['name'] as String,
            startedAt: DateTime.parse(visit.workout['started_at'] as String)
                .toUtc(),
            exerciseOrdinal: occurrence.ordinal,
            setOrdinal: ordinal,
            setClass: 'working',
            purpose: set['set_purpose'] as String,
            status: 'completed',
            repetitions: key.measurementKind == null ? reps as int : null,
            load: load,
            duration: key.measurementKind == null
                ? null
                : measurement('duration'),
            distance: key.measurementKind == null
                ? null
                : measurement('distance'),
            correctionReason:
                set['observation']['correction_reason'] as String?,
            conflict: visit.workout['conflict'] == true,
            sourceRevision: visit.workout['revision'] is int
                ? visit.workout['revision'] as int
                : null,
            localSequence: visit.workout['local_seq'] is int
                ? visit.workout['local_seq'] as int
                : null,
          ),
        );
      }
    }
  }
  points.sort((a, b) {
    final time = a.startedAt.compareTo(b.startedAt);
    if (time != 0) return time;
    final root = a.workoutId.compareTo(b.workoutId);
    if (root != 0) return root;
    final instance = a.exerciseOrdinal.compareTo(b.exerciseOrdinal);
    return instance != 0 ? instance : a.setOrdinal.compareTo(b.setOrdinal);
  });
  return MeasuredProgress(history.key, points, unsupported, name: history.name);
}
