import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/owned_fixture.dart';

/// Discard one real response after FastAPI has committed it. Every captured
/// receipt below comes from the production HTTP endpoint.
class ResolutionHttp extends HttpSyncTransport {
  ResolutionHttp(super.base, super.accessToken)
    : super(allowLoopbackHttp: true);

  bool dropNext = false;
  final requests = <String>[];
  final receipts = <Json>[];

  @override
  Future<SyncTransport> beginCycle() async => this;

  @override
  Future<Json> resolveWorkout(String frozenBody) async {
    requests.add(frozenBody);
    final receipt = await super.resolveWorkout(frozenBody);
    receipts.add(receipt);
    if (dropNext) {
      dropNext = false;
      throw const SyncFailure('response_lost', retryable: true);
    }
    return receipt;
  }
}

void main() {
  final endpoint = Platform.environment['DM_SYNC_ENDPOINT'];
  final enabled = endpoint != null;
  late Directory directory;
  late File file;
  late TrainingDatabase localDb;
  late TrainingDatabase peerDb;
  late WorkoutRepository local;
  late WorkoutRepository peer;
  late ResolutionHttp transport;
  late HttpSyncTransport legacy;
  late SyncCoordinator localSync;
  late SyncCoordinator peerSync;
  late String id;
  late String frozenEdit;

  int reps(Json workout) =>
      allSets(workout).first['observation']['actual']['reps'] as int;

  Future<void> reopen() async {
    await localSync.close();
    local.dispose();
    await localDb.close();
    localDb = TrainingDatabase.open(file);
    local = WorkoutRepository(localDb, peer.ownerId);
    await local.initialize();
    localSync = SyncCoordinator(local, transport);
  }

  setUp(() async {
    if (!enabled) return;
    final base = Uri.parse(endpoint);
    final owner = Platform.environment['DM_SYNC_OWNER']!;
    final token = Platform.environment['DM_SYNC_TOKEN']!;
    directory = await Directory.systemTemp.createTemp('connected-resolution-');
    file = File('${directory.path}/local.sqlite');
    localDb = TrainingDatabase.open(file);
    peerDb = TrainingDatabase.open(File('${directory.path}/peer.sqlite'));
    local = WorkoutRepository(localDb, owner);
    peer = WorkoutRepository(peerDb, owner);
    await local.initialize();
    await peer.initialize();
    transport = ResolutionHttp(base, () async => token);
    legacy = HttpSyncTransport(
      base,
      () async => token,
      allowLoopbackHttp: true,
    );
    localSync = SyncCoordinator(local, transport);
    peerSync = SyncCoordinator(peer, legacy);

    id = await local.startFoundationWorkout();
    await localSync.synchronize(force: true);
    await peerSync.synchronize(force: true);
    await local.commit(
      id,
      'record_set',
      recordPayload((await local.workout(id))!, reps: 7),
    );
    frozenEdit = (await local.prepareHead(id))!;
    await peer.commit(
      id,
      'record_set',
      recordPayload((await peer.workout(id))!, reps: 9),
    );
    await peerSync.synchronize(force: true);
    await localSync.synchronize(force: true);
    final review = (await local.workoutConflictReview(id))!;
    expect(reps(review.local), 7);
    expect(reps(review.cloud!), 9);
    expect(review.cloudRevision, 2);
  });

  tearDown(() async {
    if (!enabled) return;
    await localSync.close();
    await peerSync.close();
    local.dispose();
    peer.dispose();
    transport.close();
    legacy.close();
    await localDb.close();
    await peerDb.close();
    await deleteOwnedTemporaryDirectory(directory, 'connected-resolution-');
  });

  Future<String> queueOffline() async {
    localSync.foreground(false);
    await local.queueKeepLocal((await local.workoutConflictReview(id))!);
    final request = (await local.pendingWorkoutResolutions()).single;
    await localSync.synchronize(force: true);
    expect(transport.requests, isEmpty);
    expect((await local.workout(id))!['conflict'], true);
    return request;
  }

  Future<void> verifyConvergence(int revision) async {
    expect(await local.workoutConflictReview(id), isNull);
    expect(await local.pendingWorkoutResolutions(), isEmpty);
    expect(await local.pendingCount(), 0);
    final archive = await localDb
        .customSelect('SELECT archived_outbox FROM workout_resolutions')
        .getSingle();
    expect(
      jsonDecode(archive.read<String>('archived_outbox')).single['frozen_body'],
      frozenEdit,
    );
    final oldCursor = (await peer.syncMetadata())['cursor'] as String;
    await expectLater(
      legacy.pull(oldCursor),
      throwsA(
        isA<SyncFailure>().having(
          (error) => error.code,
          'code',
          'bootstrap_required',
        ),
      ),
    );
    await peerSync.synchronize(force: true);
    final onPeer = (await peer.workout(id))!;
    final onLocal = (await local.workout(id))!;
    expect(onPeer['revision'], revision);
    expect(onPeer['conflict'], false);
    expect(reps(onPeer), 7);
    expect(onLocal['revision'], revision);
    expect(onLocal['exercises'], onPeer['exercises']);

    final cursor = (await peer.syncMetadata())['cursor'] as String;
    final snapshot = await legacy.bootstrap(peer.newId());
    final roots = <Json>[];
    for (var i = 0; i < snapshot.pageCount; i++) {
      roots.addAll((await legacy.page(snapshot.token, i)).roots.cast<Json>());
    }
    final root = roots.singleWhere((item) => item['aggregate_id'] == id);
    expect(root['revision'], revision);
    expect(reps(root), 7);
    await local.commit(id, 'complete_session', {});
    await localSync.synchronize(force: true);
    final after = await legacy.pull(cursor);
    expect(after.changes.single['operation']['command'], 'complete_session');
    await peerSync.synchronize(force: true);
    expect((await peer.workout(id))!['status'], 'completed');
    expect((await local.workout(id))!['status'], 'completed');
  }

  test(
    'Keep local resumes an offline queue and converges through contract 1',
    () async {
      final body = await queueOffline();
      await reopen();
      expect(await local.pendingWorkoutResolutions(), [body]);
      await localSync.synchronize(force: true);
      expect(transport.requests, [body]);
      expect(transport.receipts.single['status'], 'accepted');
      await verifyConvergence(3);
    },
    skip: !enabled,
  );

  test('Keep local retries exact bytes after losing a committed HTTP acknowledgement', () async {
    final body = await queueOffline();
    await reopen();
    transport.dropNext = true;
    await localSync.synchronize(force: true);
    expect(transport.receipts.single['status'], 'accepted');
    expect(await local.pendingWorkoutResolutions(), [body]);
    expect((await local.workout(id))!['conflict'], true);
    await reopen();
    await localSync.synchronize(force: true);
    expect(transport.requests, [body, body]);
    expect(transport.receipts.last, {
      ...transport.receipts.first,
      'status': 'duplicate',
    });
    await verifyConvergence(3);
  }, skip: !enabled);

  for (final generationChanged in [false, true]) {
    test(
      'Keep local retains the local branch after a ${generationChanged ? 'server generation change' : 'stale server revision'}',
      () async {
        final before = (await local.workout(id))!;
        final body = await queueOffline();
        if (generationChanged) {
          final client = HttpClient();
          try {
            final request = await client.postUrl(
              Uri.parse(endpoint!).resolve('/__test__/rotate-generation'),
            );
            request.headers.set(
              'Authorization',
              'Bearer ${Platform.environment['DM_SYNC_TOKEN']}',
            );
            final response = await request.close();
            expect(response.statusCode, 200);
            await response.drain<void>();
          } finally {
            client.close(force: true);
          }
        } else {
          await peer.commit(id, 'complete_session', {});
          await peerSync.synchronize(force: true);
        }
        await reopen();
        await localSync.synchronize(force: true);
        expect(transport.requests, [body]);
        final code = generationChanged
            ? 'generation_conflict'
            : 'revision_conflict';
        expect(transport.receipts.single['error']['code'], code);
        expect(await local.pendingWorkoutResolutions(), isEmpty);
        final review = (await local.workoutConflictReview(id))!;
        expect(review.resolutionError, code);
        expect(review.local, before);
        expect(reps(review.cloud!), 9);
        expect(review.cloudRevision, generationChanged ? 2 : 3);
        final frozen = await localDb
            .customSelect(
              "SELECT frozen_body FROM outbox WHERE state='conflict'",
            )
            .getSingle();
        expect(frozen.read<String>('frozen_body'), frozenEdit);
        expect(await local.pendingCount(), 1);
      },
      skip: !enabled,
    );
  }
}
