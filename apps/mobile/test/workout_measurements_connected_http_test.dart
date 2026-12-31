import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/exercise_history.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/measured_workout.dart' show readMeasuredWorkout;
import 'support/owned_fixture.dart';

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test('measured workouts restore offline and retain concurrent edits on v6', () async {
    final transport = HttpSyncTransport(
      Uri.parse(endpoint!),
      () async => env['DM_SYNC_TOKEN_B'],
      allowLoopbackHttp: true,
      measuredWorkoutSyncEnabled: true,
    );
    addTearDown(transport.close);
    final owner = (await transport.initializeAccount()).ownerId;
    final directory = await Directory.systemTemp.createTemp('measure-workout-');
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'measure-workout-'),
    );
    final file = File('${directory.path}/local.sqlite');
    var db = TrainingDatabase.open(file);
    var local = WorkoutRepository(db, owner);
    await local.initialize();
    var sync = SyncCoordinator(local, transport);
    sync.foreground(false);
    addTearDown(() async {
      await sync.close();
      local.dispose();
      await db.close();
    });

    final oldSnapshot = await transport.bootstrapWorkoutEdits(local.newId());
    final id = await local.startEmptyWorkout();
    final frozen = (await local.prepareHead(id))!;
    final plank = measuredExercises.first.prescription(local.newId);
    final carry = measuredExercises.last.prescription(local.newId);
    for (final exercise in [plank, carry]) {
      final reviewed = (await local.workout(id))!;
      await local.editActiveWorkout(
        id,
        reviewed['local_seq'] as int,
        'add_measured_exercise',
        {'exercise': exercise},
      );
    }

    Future<void> record(
      Json exercise,
      int index,
      int sequence,
      Json actual,
    ) async {
      await local.commit(id, 'record_measurement', {
        'session_exercise_id': exercise['session_exercise_id'],
        'set_id': exercise['sets'][index]['set_id'],
        'execution_status': 'completed',
        'actual': actual,
        'completion_seq': sequence,
        'order_source': 'logged',
      });
    }

    final plankDuration = {'value': '0.75', 'unit': 'min'};
    final load = {'value': '45.5', 'unit': 'lb', 'basis': 'per_implement'};
    final distance = {'value': '0.04', 'unit': 'km'};
    await record(plank, 0, 1, {'load': null, 'duration': plankDuration});
    await record(carry, 0, 2, {'load': load, 'distance': distance});
    await record(carry, 1, 3, {
      'load': load,
      'distance': {'value': '35', 'unit': 'm'},
      'duration': {'value': '18.5', 'unit': 's'},
    });
    final draftId = carry['sets'][2]['set_id'] as String;
    await local.saveDraft(draftId, {'distance': '40', 'distance_unit': 'm'});
    await sync.close();
    local.dispose();
    await db.close();
    db = TrainingDatabase.open(file);
    local = WorkoutRepository(db, owner);
    await local.initialize();
    sync = SyncCoordinator(local, transport);
    expect(await local.prepareHead(id), frozen);
    expect(await local.pendingCount(), 6);

    await sync.synchronize(force: true);
    expect(sync.status.code, isNull);
    expect(await local.pendingCount(), 0);
    expect(await local.draft(draftId), {
      'distance': '40',
      'distance_unit': 'm',
    });

    const upgraded = 'upgrade_required';
    await expectLater(
      transport.pullWorkoutEdits(null),
      throwsA(isA<SyncFailure>().having((e) => e.code, 'code', upgraded)),
    );
    await expectLater(
      transport.workoutEditPage(oldSnapshot.token, 0),
      throwsA(isA<SyncFailure>().having((e) => e.code, 'code', upgraded)),
    );

    final peerDb = TrainingDatabase.open(File('${directory.path}/peer.sqlite'));
    final peer = WorkoutRepository(peerDb, owner);
    await peer.initialize();
    final peerSync = SyncCoordinator(peer, transport);
    addTearDown(() async {
      await peerSync.close();
      peer.dispose();
      await peerDb.close();
    });
    await peerSync.synchronize(force: true);
    expect(peerSync.status.code, isNull);
    final restored = (await peer.workout(id))!;
    final reps = allSets(restored)
        .where((s) => s['observation'] != null)
        .map((s) => s['observation']['actual'] as Json)
        .toList();
    expect(reps, hasLength(3));
    expect(reps.first['duration'], plankDuration);
    expect(reps[1]['distance'], distance);
    expect(reps[2]['duration'], {'value': '18.5', 'unit': 's'});
    expect(reps[2]['load'], load);
    expect(reps.every((value) => !value.containsKey('reps')), isTrue);

    Future<void> correct(WorkoutRepository repo, String value) async {
      final workout = (await repo.workout(id))!;
      final observed =
          workout['exercises'][1]['sets'][1]['observation'] as Json;
      final payload = copyJson(observed)
        ..remove('occurred_at')
        ..remove('recorded_at');
      payload['actual']['distance']['value'] = value;
      payload['correction_reason'] = 'Measured the route again';
      await repo.correctReviewedMeasurement(id, payload, observed);
    }

    await correct(local, '36');
    await correct(peer, '37');
    await peerSync.synchronize(force: true);
    await sync.synchronize(force: true);
    final conflict = (await local.workoutConflictReview(id))!;
    expect(conflict.hasStructuralDifference, false);
    await local.queueKeepLocal(conflict, contract5: true);
    await sync.synchronize(force: true);
    expect(sync.status.code, isNull);
    expect(await local.workoutConflictReview(id), isNull);
    await peerSync.synchronize(force: true);
    final converged = (await peer.workout(id))!;
    expect(
      converged['exercises'][1]['sets'][1]['observation']['actual']['distance']['value'],
      '36',
    );
    expect(await local.draft(draftId), {
      'distance': '40',
      'distance_unit': 'm',
    });

    await local.commit(id, 'complete_session', {});
    await sync.synchronize(force: true);
    await peerSync.synchronize(force: true);
    expect(peerSync.status.phase, SyncPhase.synchronized);
    final holdProgress = (await readMeasuredWorkout(peer, exerciseKey(plank)))!;
    expect(holdProgress.measurementRecords.single.source.duration, (
      value: '0.75',
      unit: 'min',
    ));
    final carryProgress = (await readMeasuredWorkout(
      peer,
      exerciseKey(carry),
    ))!;
    expect(
      carryProgress.measurementRecords.map((record) => record.source.distance),
      [(value: '0.04', unit: 'km'), (value: '36', unit: 'm')],
    );
  }, skip: endpoint == null);
}
