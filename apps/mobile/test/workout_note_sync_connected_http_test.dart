import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/owned_fixture.dart';

class _DropFirstWrite extends HttpSyncTransport {
  _DropFirstWrite(super.base, super.accessToken)
    : super(allowLoopbackHttp: true);

  final bodies = <String>[];

  @override
  Future<SyncTransport> beginCycle() async => this;

  @override
  Future<PrivateNoteResultDto> saveWorkoutNote(
    String sessionId,
    String body,
  ) async {
    bodies.add(body);
    final result = await super.saveWorkoutNote(sessionId, body);
    if (bodies.length == 1) {
      throw const SyncFailure('connection_dropped', retryable: true);
    }
    return result;
  }
}

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'private notes restore after reinstall and retain concurrent offline edits',
    () async {
      final base = Uri.parse(endpoint!);
      Future<String?> token() async => env['DM_SYNC_TOKEN_B'];
      final transport = _DropFirstWrite(base, token);
      final peerTransport = HttpSyncTransport(
        base,
        token,
        allowLoopbackHttp: true,
        measuredWorkoutSyncEnabled: true,
      );
      addTearDown(transport.close);
      addTearDown(peerTransport.close);
      final owner = (await transport.initializeAccount()).ownerId;
      final directory = await Directory.systemTemp.createTemp(
        'note-sync-connected-',
      );
      addTearDown(
        () => deleteOwnedTemporaryDirectory(directory, 'note-sync-connected-'),
      );

      final localFile = File('${directory.path}/local.sqlite');
      var localDb = TrainingDatabase.open(localFile);
      var local = WorkoutRepository(localDb, owner);
      var localSync = SyncCoordinator(local, transport);
      addTearDown(() async {
        await localSync.close();
        local.dispose();
        await localDb.close();
      });
      await local.initialize();
      final id = await local.startFoundationWorkout();
      await local.saveWorkoutNote(id, 'Existing device-only cue', 0);
      await localSync.synchronize(force: true);
      localSync.watchWorkoutNote(id);
      await localSync.synchronize(force: true);
      final original = await local.readWorkoutNote(id);
      expect(original.body, 'Existing device-only cue');
      expect(original.cloud?['body'], isNull);
      expect(original.cloud?['revision'], 0);
      expect(transport.bodies, isEmpty);

      await local.saveWorkoutNote(
        id,
        original.body!,
        original.revision,
        sync: true,
      );
      final frozen = await local.pendingWorkoutNoteBody(id);
      expect(frozen, isNotNull);
      await localSync.synchronize(force: true);
      expect(localSync.status.code, 'connection_dropped');
      expect(await local.pendingWorkoutNoteBody(id), frozen);
      await localSync.close();
      local.dispose();
      await localDb.close();

      localDb = TrainingDatabase.open(localFile);
      local = WorkoutRepository(localDb, owner);
      await local.initialize();
      localSync = SyncCoordinator(local, transport);
      expect(await local.pendingWorkoutNoteBody(id), frozen);
      await localSync.synchronize(force: true);
      expect(localSync.status.code, isNull);
      expect(await local.pendingWorkoutNoteBody(id), isNull);
      expect(transport.bodies, [frozen, frozen]);

      final peerDb = TrainingDatabase.open(
        File('${directory.path}/reinstalled.sqlite'),
      );
      final peer = WorkoutRepository(peerDb, owner);
      final peerSync = SyncCoordinator(peer, peerTransport);
      addTearDown(() async {
        await peerSync.close();
        peer.dispose();
        await peerDb.close();
      });
      await peer.initialize();
      peerSync.watchWorkoutNote(id);
      await peerSync.synchronize(force: true);
      final restored = await peer.readWorkoutNote(id);
      expect(restored.body, original.body);

      final reviewedLocal = await local.readWorkoutNote(id);
      await local.saveWorkoutNote(
        id,
        'First device edit',
        reviewedLocal.revision,
      );
      await peer.saveWorkoutNote(id, 'Second device edit', restored.revision);
      await peerSync.synchronize(force: true);
      await localSync.synchronize(force: true);
      final conflict = await local.readWorkoutNote(id);
      expect(conflict.conflicted, true);
      expect(conflict.body, 'First device edit');
      expect(conflict.cloud?['body'], 'Second device edit');
      expect(await local.pendingWorkoutNoteBody(id), isNull);
      await local.saveWorkoutNote(
        id,
        conflict.body!,
        conflict.revision,
        sync: true,
      );
      await localSync.synchronize(force: true);
      await peerSync.synchronize(force: true);
      final converged = await peer.readWorkoutNote(id);
      expect(converged.body, 'First device edit');

      await peer.saveWorkoutNote(id, '', converged.revision);
      await peerSync.synchronize(force: true);
      localSync.watchWorkoutNote(id);
      await localSync.synchronize(force: true);
      expect((await local.readWorkoutNote(id)).body, isNull);
    },
    skip: endpoint == null,
  );
}
