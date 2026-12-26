import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_conflict_review.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/owned_fixture.dart';

class ResolutionHttpWidgetsBinding extends LiveTestWidgetsFlutterBinding {
  @override
  bool get overrideHttpClient => false;
}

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
  if (enabled) ResolutionHttpWidgetsBinding();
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

  String draftSet(Json workout) =>
      allSets(workout).elementAt(1)['set_id'] as String;

  Future<String> queueOffline({bool keepRemote = false}) async {
    localSync.foreground(false);
    final review = (await local.workoutConflictReview(id))!;
    if (keepRemote) {
      await local.saveDraft(draftSet(review.local), {'reps': '11'});
      await local.queueConfirmedKeepRemote(review);
    } else {
      await local.queueKeepLocal(review);
    }
    final request = (await local.pendingWorkoutResolutions()).single;
    await localSync.synchronize(force: true);
    expect(transport.requests, isEmpty);
    expect((await local.workout(id))!['conflict'], true);
    return request;
  }

  Future<void> verifyConvergence(int revision, {Json? replaced}) async {
    final keepRemote = replaced != null;
    final chosenReps = keepRemote ? 9 : 7;
    expect(await local.workoutConflictReview(id), isNull);
    expect(await local.pendingWorkoutResolutions(), isEmpty);
    expect(await local.pendingCount(), 0);
    final archive = await localDb
        .customSelect('SELECT archived_outbox FROM workout_resolutions')
        .getSingle();
    final archived = jsonDecode(archive.read<String>('archived_outbox'));
    if (keepRemote) {
      expect(archived['workout'], replaced);
      expect(archived['outbox'].single['frozen_body'], frozenEdit);
      final draft = archived['drafts'].single as Json;
      expect(draft['set_id'], draftSet(replaced));
      expect(jsonDecode(draft['values_json'] as String), {'reps': '11'});
      expect(await local.draft(draftSet(replaced)), isNull);
    } else {
      expect(archived.single['frozen_body'], frozenEdit);
    }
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
    expect(reps(onPeer), chosenReps);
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
    expect(reps(root), chosenReps);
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

  testWidgets(
    'Keep remote confirms in the app, resumes offline work and converges through contract 1',
    (tester) async {
      final before = (await local.workout(id))!;
      final setId = draftSet(before);
      await local.saveDraft(setId, {'reps': '11'});
      localSync.foreground(false);
      final ui = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(local)],
      );
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: ui,
            child: MaterialApp(
              home: WorkoutConflictReviewScreen(
                sessionId: id,
                repository: local,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final button = find.text('Keep remote version');
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('Keep remote version?'), findsOneWidget);
        expect(await local.pendingWorkoutResolutions(), isEmpty);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(await local.pendingWorkoutResolutions(), isEmpty);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Replace local changes'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Keep remote is queued.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(transport.requests, isEmpty);
        expect(await local.workout(id), before);
        expect(await local.draft(setId), {'reps': '11'});
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        ui.dispose();
      }
      final body = (await local.pendingWorkoutResolutions()).single;
      expect(jsonDecode(body)['confirmed'], true);
      await reopen();
      expect(await local.pendingWorkoutResolutions(), [body]);
      expect(await local.workout(id), before);
      expect(await local.draft(setId), {'reps': '11'});
      await localSync.synchronize(force: true);
      expect(transport.requests, [body]);
      expect(transport.receipts.single['status'], 'accepted');
      await verifyConvergence(3, replaced: before);
    },
    skip: !enabled,
  );

  test('Keep remote retries lost acknowledgement and rolls back an interrupted local installation', () async {
    final before = (await local.workout(id))!;
    final setId = draftSet(before);
    final body = await queueOffline(keepRemote: true);
    await reopen();
    transport.dropNext = true;
    await localSync.synchronize(force: true);
    final receipt = transport.receipts.single;
    expect(receipt['status'], 'accepted');
    expect(await local.pendingWorkoutResolutions(), [body]);
    expect(await local.workout(id), before);
    expect(await local.draft(setId), {'reps': '11'});

    await reopen();
    // Abort the final conflict-clear write after the preceding archive and
    // replacement writes have run inside the acknowledgement transaction.
    await localDb.customStatement("""
        CREATE TRIGGER fail_remote_install BEFORE UPDATE OF has_conflict ON sessions
        WHEN OLD.has_conflict=1 AND NEW.has_conflict=0
        BEGIN SELECT RAISE(ABORT, 'interrupted resolution install'); END
      """);
    await localSync.synchronize(force: true);
    expect(transport.receipts.last, {...receipt, 'status': 'duplicate'});
    expect(await local.pendingWorkoutResolutions(), [body]);
    expect(await local.workout(id), before);
    expect(await local.draft(setId), {'reps': '11'});
    expect(await local.pendingCount(), 1);
    final row = await localDb
        .customSelect('SELECT state,archived_outbox FROM workout_resolutions')
        .getSingle();
    expect(row.read<String>('state'), 'pending');
    expect(row.readNullable<String>('archived_outbox'), isNull);

    await localDb.customStatement('DROP TRIGGER fail_remote_install');
    await reopen();
    await localSync.synchronize(force: true);
    expect(transport.requests, [body, body, body]);
    expect(transport.receipts.last, {...receipt, 'status': 'duplicate'});
    await verifyConvergence(3, replaced: before);
  }, skip: !enabled);

  for (final keepRemote in [false, true]) {
    for (final generationChanged in [false, true]) {
      test(
        'Keep ${keepRemote ? 'remote' : 'local'} retains the local branch after a ${generationChanged ? 'server generation change' : 'stale server revision'}',
        () async {
          final before = (await local.workout(id))!;
          final body = await queueOffline(keepRemote: keepRemote);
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
          if (keepRemote) {
            expect(await local.draft(draftSet(before)), {'reps': '11'});
          }
        },
        skip: !enabled,
      );
    }
  }
}
