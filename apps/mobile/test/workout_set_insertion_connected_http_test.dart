import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/owned_fixture.dart';

void main() {
  final environment = Platform.environment;
  final endpoint = environment['DM_SYNC_ENDPOINT'];
  test('offline set insertion uses a compatible snapshot and preserves both changed workouts', () async {
    final transport = HttpSyncTransport(
      Uri.parse(endpoint!),
      () async => environment['DM_SYNC_TOKEN_B'],
      allowLoopbackHttp: true,
      structuralWorkoutSyncEnabled: true,
    );
    addTearDown(transport.close);
    final owner = (await transport.initializeAccount()).ownerId;
    final directory = await Directory.systemTemp.createTemp('workout-set-');
    addTearDown(() => deleteOwnedTemporaryDirectory(directory, 'workout-set-'));
    final deviceFile = File('${directory.path}/device.sqlite');
    var database = TrainingDatabase.open(deviceFile);
    final peerDatabase = TrainingDatabase.open(
      File('${directory.path}/peer.sqlite'),
    );
    var local = WorkoutRepository(database, owner);
    final peer = WorkoutRepository(peerDatabase, owner);
    await local.initialize();
    await peer.initialize();
    var sync = SyncCoordinator(local, transport);
    final other = SyncCoordinator(peer, transport);
    addTearDown(() async {
      await sync.close();
      await other.close();
      local.dispose();
      peer.dispose();
      await database.close();
      await peerDatabase.close();
    });

    final id = await local.startEmptyWorkout();
    final exercise = curatedExercises.first.prescription(local.newId);
    final exerciseId = exercise['session_exercise_id'];
    await local.editActiveWorkout(
      id,
      (await local.workout(id))!['local_seq'] as int,
      'add_exercise',
      {'exercise': exercise},
    );
    await local.commit(
      id,
      'record_set',
      recordPayload((await local.workout(id))!),
    );
    await sync.synchronize(force: true);
    await other.synchronize(force: true);
    final before = (await local.workout(id))!;
    final observed = allSets(before).first['observation'];
    final draftId = exercise['sets'][1]['set_id'] as String;
    await local.saveDraft(draftId, {'reps': '7'});

    Future<String> append(
      WorkoutRepository repository,
      String classification,
    ) async {
      final setId = repository.newId();
      final state = (await repository.workout(id))!;
      await repository.editActiveWorkout(
        id,
        state['local_seq'] as int,
        'add_set',
        {
          'exercise_id': exerciseId,
          'set': {
            'set_id': setId,
            'set_class': classification,
            'set_purpose': 'regular',
            'planned': {'rest_seconds': 0},
          },
        },
      );
      return setId;
    }

    sync.foreground(false);
    final first = await append(local, 'warmup');
    final frozen = (await local.prepareHead(id))!;
    final latestCursor = (await peer.syncMetadata())['cursor'] as String;
    await sync.close();
    local.dispose();
    await database.close();
    database = TrainingDatabase.open(deviceFile);
    local = WorkoutRepository(database, owner);
    await local.initialize();
    sync = SyncCoordinator(local, transport);
    expect(await local.prepareHead(id), frozen);
    await sync.synchronize(force: true);
    await sync.synchronize(force: true);
    expect(await local.pendingCount(), 0);
    await expectLater(
      transport.pullWorkoutEdits(latestCursor),
      throwsA(
        isA<SyncFailure>().having(
          (error) => error.code,
          'code',
          'bootstrap_required',
        ),
      ),
    );
    await other.synchronize(force: true);
    expect(allSets((await peer.workout(id))!).last['set_id'], first);
    expect(allSets((await local.workout(id))!).first['observation'], observed);
    expect(await local.draft(draftId), {'reps': '7'});

    final mine = await append(local, 'working');
    final theirs = await append(peer, 'warmup');
    await other.synchronize(force: true);
    await other.synchronize(force: true);
    await sync.synchronize(force: true);
    final review = (await local.workoutConflictReview(id))!;
    expect(allSets(review.local).last['set_id'], mine);
    expect(allSets(review.cloud!).last['set_id'], theirs);
    await local.queueConfirmedStructuralKeepLocal(review);
    await sync.synchronize(force: true);
    expect(await local.workoutConflictReview(id), isNull);
    final roots = await local.workouts();
    expect(roots, hasLength(2));
    final retained = roots.singleWhere(
      (workout) => workout['aggregate_id'] != id,
    );
    expect(allSets(retained).last['set_class'], 'warmup');
    expect(allSets((await local.workout(id))!).last['set_id'], mine);
    expect(await local.draft(draftId), {'reps': '7'});
  }, skip: endpoint == null);
}
