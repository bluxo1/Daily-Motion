import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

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
    },
    skip: endpoint == null,
  );
}
