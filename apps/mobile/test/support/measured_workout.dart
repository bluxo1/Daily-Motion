import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/exercise_history.dart';
import 'package:daily_motion/domain/measured_progress.dart';
import 'package:daily_motion/domain/workout.dart';

Future<({String id, ExerciseKey hold, ExerciseKey carry})>
completeMeasuredWorkout(WorkoutRepository repository) async {
  final id = await repository.startEmptyWorkout();
  final hold = measuredExercises.first.prescription(repository.newId);
  final carry = measuredExercises.last.prescription(repository.newId);
  for (final exercise in [hold, carry]) {
    final current = (await repository.workout(id))!;
    await repository.editActiveWorkout(
      id,
      current['local_seq'] as int,
      'add_measured_exercise',
      {'exercise': exercise},
    );
  }
  Future<void> record(Json exercise, int ordinal, int sequence, Json actual) =>
      repository.commit(id, 'record_measurement', {
        'session_exercise_id': exercise['session_exercise_id'],
        'set_id': exercise['sets'][ordinal]['set_id'],
        'execution_status': 'completed',
        'actual': actual,
        'completion_seq': sequence,
        'order_source': 'logged',
      });
  await record(hold, 0, 1, {
    'load': null,
    'duration': {'value': '0.750', 'unit': 'min'},
  });
  for (final (i, value) in ['50.000', '40.0'].indexed) {
    await record(carry, i, i + 2, {
      'load': {'value': '20.00', 'unit': 'kg', 'basis': 'per_implement'},
      'distance': {'value': value, 'unit': 'm'},
      'duration': {'value': '19.50', 'unit': 's'},
    });
  }
  await repository.commit(id, 'complete_session', {});
  return (id: id, hold: exerciseKey(hold), carry: exerciseKey(carry));
}

Future<void> correctFirstCarry(WorkoutRepository repository, String id) async {
  final current = (await repository.workout(id))!;
  final observed = current['exercises'][1]['sets'][0]['observation'] as Json;
  final correction = copyJson(observed)
    ..remove('occurred_at')
    ..remove('recorded_at')
    ..['correction_reason'] = 'Reviewed distance and unit';
  correction['actual']['distance'] = {'value': '0.055000', 'unit': 'km'};
  await repository.correctReviewedMeasurement(id, correction, observed);
}

Future<void> undoFirstCarry(WorkoutRepository repository, String id) async {
  final current = (await repository.workout(id))!;
  final carry = current['exercises'][1] as Json;
  await repository.undoReviewedSet(id, carry, carry['sets'][0] as Json);
}

Future<MeasuredProgress?> readMeasuredWorkout(
  WorkoutRepository repository,
  ExerciseKey key,
) async {
  final history = buildExerciseHistory(await repository.workouts())
      .byExercise[key];
  return history == null ? null : buildMeasuredProgress(history);
}
