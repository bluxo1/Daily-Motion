import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/owned_fixture.dart';

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'private notes remain local while workout sync crosses reader versions',
    () async {
      final legacy = HttpSyncTransport(
        Uri.parse(endpoint!),
        () async => env['DM_SYNC_TOKEN_B'],
        allowLoopbackHttp: true,
      );
      final measured = HttpSyncTransport(
        Uri.parse(endpoint),
        () async => env['DM_SYNC_TOKEN_B'],
        allowLoopbackHttp: true,
        measuredWorkoutSyncEnabled: true,
      );
      addTearDown(legacy.close);
      addTearDown(measured.close);
      final owner = (await legacy.initializeAccount()).ownerId;

      final directory = await Directory.systemTemp.createTemp(
        'notes-connected-',
      );
      addTearDown(
        () => deleteOwnedTemporaryDirectory(directory, 'notes-connected-'),
      );
      final localDb = TrainingDatabase.open(
        File('${directory.path}/local.sqlite'),
      );
      final peerDb = TrainingDatabase.open(
        File('${directory.path}/peer.sqlite'),
      );
      final local = WorkoutRepository(localDb, owner);
      final peer = WorkoutRepository(peerDb, owner);
      final localSync = SyncCoordinator(local, legacy);
      final peerSync = SyncCoordinator(peer, measured);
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

      final id = await local.startFoundationWorkout();
      final frozen = await local.prepareHead(id);
      await local.saveWorkoutNote(id, 'Local-only cue for the next workout', 0);
      expect(await local.prepareHead(id), frozen);
      await localSync.synchronize(force: true);
      expect(localSync.status.code, isNull);
      expect(await local.pendingCount(), 0);

      await peerSync.synchronize(force: true);
      expect(peerSync.status.code, isNull);
      expect((await peer.readWorkoutNote(id)).body, isNull);
      await peer.commit(
        id,
        'record_set',
        recordPayload((await peer.workout(id))!, reps: 6),
      );
      await peerSync.synchronize(force: true);
      expect(peerSync.status.code, isNull);
      expect(await peer.pendingCount(), 0);

      await localSync.synchronize(force: true);
      expect(localSync.status.code, isNull);
      expect(
        allSets((await local.workout(id))!)
            .first['observation']['actual']['reps'],
        6,
      );
      expect(
        (await local.readWorkoutNote(id)).body,
        'Local-only cue for the next workout',
      );
    },
    skip: endpoint == null,
  );
}
