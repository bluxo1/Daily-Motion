import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/routine.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show create, recordPayload;
import 'supersets_test.dart' show groupedPlan, recordGroupMember;
import 'support/owned_fixture.dart';

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'grouped routines and offline workout rounds converge across devices',
    () async {
      HttpSyncTransport transport({bool supersets = true}) => HttpSyncTransport(
        Uri.parse(endpoint!),
        () async => env['DM_SYNC_TOKEN_B'],
        allowLoopbackHttp: true,
        supersetSyncEnabled: supersets,
      );
      final cloud = transport();
      final legacy = transport(supersets: false);
      addTearDown(cloud.close);
      addTearDown(legacy.close);
      final owner = (await cloud.initializeAccount()).ownerId;
      expect((await legacy.me()).schemaVersion, 1);
      final directory = await Directory.systemTemp.createTemp(
        'supersets-connected-',
      );
      addTearDown(
        () => deleteOwnedTemporaryDirectory(directory, 'supersets-connected-'),
      );
      final file = File('${directory.path}/local.sqlite');
      final initialDb = TrainingDatabase.open(file);
      final initial = WorkoutRepository(initialDb, owner);
      await initial.initialize();
      final routine = await initial.saveRoutine(
        id: initial.newId(),
        expectedRevision: 0,
        plan: groupedPlan(),
      );
      final id = await initial.startRoutine(
        routineId: routine.id,
        templateId: routine.templateId,
        attemptId: initial.newId(),
        timezone: 'UTC',
      );
      final frozen = await initial.prepareHead(id, supersets: true);
      await initial.commit(
        id,
        'record_set',
        recordGroupMember((await initial.workout(id))!, 0),
      );
      initial.dispose();
      await initialDb.close();

      final localDb = TrainingDatabase.open(file);
      final peerDb = TrainingDatabase.open(
        File('${directory.path}/peer.sqlite'),
      );
      final local = WorkoutRepository(localDb, owner);
      final peer = WorkoutRepository(peerDb, owner);
      final peerTransport = transport();
      addTearDown(peerTransport.close);
      final localSync = SyncCoordinator(local, cloud);
      final peerSync = SyncCoordinator(peer, peerTransport);
      addTearDown(() async {
        await localSync.close();
        await peerSync.close();
        local.dispose();
        peer.dispose();
        await localDb.close();
        await peerDb.close();
      });
      await local.initialize();
      await peer.initialize();
      expect(await local.prepareHead(id, supersets: true), frozen);
      await localSync.synchronize(force: true);
      expect(localSync.status.code, isNull);
      expect(await local.pendingCount(), 0);
      await expectLater(
        legacy.me(),
        throwsA(
          isA<SyncFailure>().having(
            (failure) => failure.code,
            'code',
            'upgrade_required',
          ),
        ),
      );
      await peerSync.synchronize(force: true);
      expect(peerSync.status.code, isNull);
      expect((await peer.routine(routine.id))!.plan.json, routine.plan.json);
      final restored = (await peer.workout(id))!;
      expect(
        workoutSupersets(restored),
        workoutSupersets((await local.workout(id))!),
      );
      final group = workoutSupersets(restored).single;
      expect(
        nextSupersetSet(
          group,
          (restored['exercises'] as List).cast<Json>(),
        )!.exercise['name'],
        'Second exercise',
      );
      await peer.commit(id, 'record_set', recordGroupMember(restored, 1));
      expect(await peer.timerDeadline(id), isNotNull);
      await peerSync.synchronize(force: true);
      expect(peerSync.status.code, isNull);
      await localSync.synchronize(force: true);
      expect(localSync.status.code, isNull);
      expect(completionSequence((await local.workout(id))!), 2);
      expect(await local.timerDeadline(id), isNull);

      final localBase = (await local.routine(routine.id))!;
      final peerBase = (await peer.routine(routine.id))!;
      final originalWorkout = canonicalJson((await local.workout(id))!);
      final localPlan = RoutinePlan.fromJson(
        routine.plan.json..['name'] = 'Cloud group',
      );
      final peerPlan = RoutinePlan(
        name: 'Reordered group',
        exercises: peerBase.plan.exercises.reversed.toList(),
        supersets: [
          {
            'exercise_ids':
                (peerBase.plan.supersets.single['exercise_ids'] as List)
                    .reversed
                    .toList(),
            'rest_seconds': 45,
          },
        ],
      );
      await local.saveRoutine(
        id: routine.id,
        expectedRevision: localBase.localRevision,
        plan: localPlan,
      );
      await peer.saveRoutine(
        id: routine.id,
        expectedRevision: peerBase.localRevision,
        plan: peerPlan,
      );
      await localSync.synchronize(force: true);
      await peerSync.synchronize(force: true);
      expect(peerSync.status.phase, SyncPhase.attention);
      final review = (await peer.routineConflictReview(routine.id))!;
      expect(review.cloudPlan!.json, localPlan.json);
      expect(review.local.plan.json, peerPlan.json);
      final copy = (await peer.resolveRoutineConflict(
        review,
        RoutineResolutionChoice.saveBoth,
      ))!;
      await peerSync.synchronize(force: true);
      await localSync.synchronize(force: true);
      expect(peerSync.status.phase, SyncPhase.synchronized);
      expect(localSync.status.phase, SyncPhase.synchronized);
      expect((await local.routine(copy))!.plan.json, peerPlan.json);
      expect((await local.routine(routine.id))!.plan.json, localPlan.json);
      expect(canonicalJson((await local.workout(id))!), originalWorkout);
    },
    skip: endpoint == null,
  );

  test('offline undo survives restart and reviewed conflicts converge without replaying stale sets', () async {
    final cloud = HttpSyncTransport(
      Uri.parse(endpoint!),
      () async => env['DM_SYNC_TOKEN_B'],
      allowLoopbackHttp: true,
      supersetSyncEnabled: true,
    );
    addTearDown(cloud.close);
    final owner = (await cloud.initializeAccount()).ownerId;
    final directory = await Directory.systemTemp.createTemp('undo-connected-');
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'undo-connected-'),
    );
    final localFile = File('${directory.path}/local.sqlite');
    var localDb = TrainingDatabase.open(localFile);
    var local = WorkoutRepository(localDb, owner);
    var localSync = SyncCoordinator(local, cloud);
    final peerDb = TrainingDatabase.open(File('${directory.path}/peer.sqlite'));
    final peer = WorkoutRepository(peerDb, owner);
    final peerSync = SyncCoordinator(peer, cloud);
    addTearDown(() async {
      await localSync.close();
      await peerSync.close();
      local.dispose();
      peer.dispose();
      await localDb.close();
      await peerDb.close();
    });
    await local.initialize();
    await peer.initialize();
    final id = await create(local);
    for (var index = 0; index < 3; index++) {
      final current = (await local.workout(id))!;
      await local.commit(
        id,
        'record_set',
        recordPayload(current, index: index),
      );
    }
    await local.commit(id, 'complete_session', {});
    await localSync.synchronize(force: true);
    await peerSync.synchronize(force: true);

    Future<void> correct(WorkoutRepository repository, int index) async {
      final current = (await repository.workout(id))!;
      final target = allSets(current).elementAt(index)['observation'] as Json;
      await repository.correctReviewedSet(id, {
        ...recordPayload(current, index: index, reps: 8),
        'completion_seq': target['completion_seq'],
        'correction_reason': 'Reviewed count',
      }, target);
    }

    Future<void> undo(int index) async {
      final current = (await local.workout(id))!;
      await local.undoReviewedSet(
        id,
        (current['exercises'] as List).first as Json,
        allSets(current).elementAt(index),
      );
    }

    await correct(peer, 0);
    final stale = await peer.prepareHead(id, supersets: true);
    expect(stale, isNotNull);
    await undo(0);
    await localSync.close();
    local.dispose();
    await localDb.close();
    localDb = TrainingDatabase.open(localFile);
    local = WorkoutRepository(localDb, owner);
    await local.initialize();
    localSync = SyncCoordinator(local, cloud);
    expect(allSets((await local.workout(id))!).first['observation'], isNull);
    await localSync.synchronize(force: true);
    // Snapshot-published writes can require a second bounded coordinator turn.
    if (localSync.status.code == 'bootstrap_required') {
      await localSync.synchronize(force: true);
    }
    expect(
      localSync.status.phase,
      SyncPhase.synchronized,
      reason: localSync.status.code,
    );
    await peerSync.synchronize(force: true);
    final peerConflict = (await peer.workoutConflictReview(id))!;
    expect(allSets(peerConflict.cloud!).first['observation'], isNull);
    await peer.queueConfirmedKeepRemote(peerConflict);
    await peerSync.synchronize(force: true);
    expect(allSets((await peer.workout(id))!).first['observation'], isNull);

    await undo(1);
    await correct(peer, 1);
    await peerSync.synchronize(force: true);
    await localSync.synchronize(force: true);
    final localConflict = (await local.workoutConflictReview(id))!;
    expect(allSets(localConflict.local).elementAt(1)['observation'], isNull);
    expect(
      allSets(localConflict.cloud!).elementAt(1)['observation'],
      isNotNull,
    );
    await local.queueKeepLocal(localConflict);
    await localSync.synchronize(force: true);
    expect(localSync.status.phase, SyncPhase.synchronized);
    await peerSync.synchronize(force: true);
    final after = (await peer.workout(id))!;
    expect(after['status'], 'completed');
    expect(
      allSets(after).take(2).map((set) => set['observation']),
      everyElement(isNull),
    );
    expect(allSets(after).last['observation']['completion_seq'], 3);
  }, skip: endpoint == null);
}
