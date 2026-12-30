import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workout_repository.dart';
import '../domain/workout.dart';

final repositoryProvider = Provider<WorkoutRepository>(
  (ref) => throw StateError('A verified owner repository is required.'),
);
final workoutsProvider = AsyncNotifierProvider<WorkoutController, List<Json>>(
  WorkoutController.new,
);

class WorkoutController extends AsyncNotifier<List<Json>> {
  WorkoutRepository get repository => ref.read(repositoryProvider);
  Future<void> _pending = Future.value();
  var _projectionRead = 0;

  @override
  Future<List<Json>> build() {
    ++_projectionRead;
    return ref.watch(repositoryProvider).workouts();
  }

  Future<void> _refresh(WorkoutRepository target) async {
    final read = ++_projectionRead;
    final next = await AsyncValue.guard(target.workouts);
    // A read sampled before a correction or access error must not restore old
    // presentation data. Reads stay independent of the serialized write queue.
    if (ref.mounted &&
        read == _projectionRead &&
        identical(ref.read(repositoryProvider), target)) {
      state = next;
    }
  }

  Future<void> refresh() => _refresh(repository);

  // Visible exercise editors share a UI command queue. Each command reads fresh
  // state after its predecessor and retains the repository selected at entry.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<String> start() {
    final target = repository;
    return _enqueue(() async {
      final id = await target.startFoundationWorkout();
      await _refresh(target);
      return id;
    });
  }

  Future<String> startEmpty() {
    final target = repository;
    return _enqueue(() async {
      final id = await target.startEmptyWorkout();
      await _refresh(target);
      return id;
    });
  }

  Future<void> editExercises(Json reviewed, String command, Json payload) {
    final target = repository;
    return _enqueue(() async {
      try {
        await target.editActiveWorkout(
          reviewed['aggregate_id'] as String,
          reviewed['local_seq'] as int,
          command,
          payload,
        );
      } finally {
        await _refresh(target);
      }
    });
  }

  Future<void> discardEmpty(Json reviewed) {
    final target = repository;
    return _enqueue(() async {
      await target.discardUnsentEmptyWorkout(
        reviewed['aggregate_id'] as String,
        reviewed['local_seq'] as int,
      );
      await _refresh(target);
    });
  }

  Future<void> undoRecordedSet(String id, Json exercise, Json item) {
    final target = repository;
    return _enqueue(() async {
      try {
        await target.undoReviewedSet(id, exercise, item);
      } finally {
        await _refresh(target);
      }
    });
  }

  Future<bool> record(
    String sessionId,
    Json exercise,
    Json item,
    Json entry, {
    String? reason,
  }) {
    final target = repository;
    final exerciseId = exercise['session_exercise_id'];
    final setId = item['set_id'];
    final values = copyJson(entry);
    final observation = item['observation'] as Json?;
    final reviewed = reason == null || observation == null
        ? null
        : copyJson(observation);
    final reviewedBasis = exercise['loading_basis'];
    final reviewedConvention = exercise['rep_convention'];
    return _enqueue(() async {
      final int sequence;
      var basis = reviewedBasis;
      var convention = reviewedConvention;
      var measured = exercise['measurement_kind'] != null;
      if (reason == null) {
        final workout = await target.workout(sessionId);
        require(workout != null, 'Workout not found.');
        final matches = (workout!['exercises'] as List)
            .cast<Json>()
            .where((e) => e['session_exercise_id'] == exerciseId)
            .toList();
        require(matches.length == 1, 'Exercise not found.');
        final currentExercise = matches.single;
        final sets = (currentExercise['sets'] as List)
            .cast<Json>()
            .where((s) => s['set_id'] == setId)
            .toList();
        require(sets.length == 1, 'Set not found.');
        basis = currentExercise['loading_basis'];
        convention = currentExercise['rep_convention'];
        measured = currentExercise['measurement_kind'] != null;
        sequence = completionSequence(workout) + 1;
      } else {
        require(
          reviewed != null,
          'Open a recorded set before saving a correction.',
        );
        sequence = reviewed!['completion_seq'] as int;
      }
      final status = values['execution_status'] as String;
      final load = (values['load'] as String).trim().replaceAll(',', '.');
      final effort = (values['effort'] as String).trim().replaceAll(',', '.');
      Json? quantity(String field) {
        final text =
            (values[field] as String?)?.trim().replaceAll(',', '.') ?? '';
        return text.isEmpty
            ? null
            : {'value': text, 'unit': values['${field}_unit']};
      }

      final payload = <String, dynamic>{
        'session_exercise_id': exerciseId,
        'set_id': setId,
        'execution_status': status,
        'actual': status == 'skipped'
            ? null
            : {
                'load': basis == 'bodyweight_only'
                    ? null
                    : {'value': load, 'unit': values['unit'], 'basis': basis},
                if (measured) ...{
                  'duration': ?quantity('duration'),
                  'distance': ?quantity('distance'),
                } else ...{
                  'reps': int.tryParse((values['reps'] as String).trim()),
                  'rep_convention': convention,
                },
                'effort': effort.isEmpty
                    ? null
                    : {
                        'scale': values['effort_scale'],
                        'value': effort,
                        'source': 'self_reported',
                      },
              },
        'completion_seq': sequence,
        'order_source': 'logged',
        'correction_reason': ?reason,
      };
      if (reviewed != null || measured) {
        // Use the reducer's rules to report entry errors before wire validation.
        validateObservation(payload, exercise);
        if (reviewed != null) validateCorrectionReason(reason);
      }
      try {
        final saved = reviewed == null
            ? await target.commit(
                sessionId,
                measured ? 'record_measurement' : 'record_set',
                payload,
              )
            : measured
            ? await target.correctReviewedMeasurement(
                sessionId,
                payload,
                reviewed,
              )
            : await target.correctReviewedSet(sessionId, payload, reviewed);
        await _refresh(target);
        return saved;
      } on ReviewedSetChanged {
        await _refresh(target);
        rethrow;
      }
    });
  }

  Future<void> finish(String id, {bool abandon = false}) {
    final target = repository;
    return _enqueue(() async {
      await target.commit(
        id,
        abandon ? 'abandon_session' : 'complete_session',
        {},
      );
      await _refresh(target);
    });
  }
}
