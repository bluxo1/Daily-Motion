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
import 'support/sync_server.dart';

class ResolutionServer extends SyncServer
    implements WorkoutResolutionTransport {
  final requests = <String>[];
  final results = <String, Json>{};
  bool loseResponse = false;

  @override
  Future<Json> keepLocal(String frozenBody) async {
    requests.add(frozenBody);
    final request = jsonDecode(frozenBody) as Json;
    final local = request['local'] as Json;
    final id = local['aggregate_id'] as String;
    final mutation = request['mutation_id'] as String;
    final revision = roots[id]!['revision'] as int;
    final base = {'aggregate_id': id, 'mutation_id': mutation};
    if (request['expected_generation'] != generation) {
      return {
        ...base,
        'status': 'rejected',
        'error': {'code': 'generation_conflict', 'retryable': false},
      };
    }
    if (results[mutation] case final prior?) {
      return {...prior, 'status': 'duplicate'};
    }
    if (revision != request['expected_revision']) {
      return {
        ...base,
        'status': 'conflict',
        'current_revision': revision,
        'expected_revision': request['expected_revision'],
        'error': {'code': 'revision_conflict', 'retryable': false},
      };
    }
    roots[id] = {...local, 'revision': revision + 1};
    minimumPosition = ++position;
    final receipt = results[mutation] = {
      ...base,
      'status': 'accepted',
      'accepted_revision': revision + 1,
      'accepted_at': '2026-12-24T12:00:00Z',
    };
    if (loseResponse) throw const SyncFailure('timeout', retryable: true);
    return receipt;
  }
}

void main() {
  late Directory directory;
  late File file;
  late TrainingDatabase db;
  late WorkoutRepository repo;
  late ResolutionServer server;
  late SyncCoordinator sync;
  late SyncCoordinator peerSync;
  late WorkoutRepository peer;
  late TrainingDatabase peerDb;
  late String id;
  late String frozenEdit;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('keep-local-');
    file = File('${directory.path}/owner.sqlite');
    db = TrainingDatabase.open(file);
    repo = WorkoutRepository(db, testOwner);
    await repo.initialize();
    peerDb = TrainingDatabase.open(File('${directory.path}/peer.sqlite'));
    peer = WorkoutRepository(peerDb, testOwner);
    await peer.initialize();
    server = ResolutionServer();
    sync = SyncCoordinator(repo, server);
    peerSync = SyncCoordinator(peer, server);
    id = await repo.startFoundationWorkout();
    await sync.synchronize(force: true);
    await peerSync.synchronize(force: true);
    await repo.commit(
      id,
      'record_set',
      recordPayload((await repo.workout(id))!, reps: 7),
    );
    frozenEdit = (await repo.prepareHead(id))!;
    await peer.commit(
      id,
      'record_set',
      recordPayload((await peer.workout(id))!, reps: 9),
    );
    await peerSync.synchronize(force: true);
    await sync.synchronize(force: true);
    expect((await repo.workout(id))!['conflict'], true);
  });

  tearDown(() async {
    await sync.close();
    await peerSync.close();
    repo.dispose();
    peer.dispose();
    await db.close();
    await peerDb.close();
    await deleteOwnedTemporaryDirectory(directory, 'keep-local-');
  });

  test(
    'offline queue survives lost acknowledgement and restart with exact bytes',
    () async {
      final review = (await repo.workoutConflictReview(id))!;
      await repo.queueKeepLocal(review);
      await repo.queueKeepLocal(review);
      final body = (await repo.pendingWorkoutResolutions()).single;
      final request = jsonDecode(body) as Json;
      expect(request['expected_generation'], testGeneration);
      expect(request['expected_revision'], 2);
      expect(server.requests, isEmpty);
      expect(await repo.prepareHead(id), isNull);
      await expectLater(
        repo.commit(id, 'record_set', recordPayload(review.local, index: 1)),
        throwsA(isA<WorkoutValidation>()),
      );

      server.loseResponse = true;
      await sync.synchronize(force: true);
      expect(await repo.pendingWorkoutResolutions(), [body]);
      expect((await repo.workout(id))!['conflict'], true);

      await sync.close();
      repo.dispose();
      await db.close();
      db = TrainingDatabase.open(file);
      repo = WorkoutRepository(db, testOwner);
      await repo.initialize();
      sync = SyncCoordinator(repo, server);
      expect(await repo.pendingWorkoutResolutions(), [body]);
      await sync.synchronize(force: true);

      expect(server.requests, [body, body]);
      expect(server.results, hasLength(1));
      expect(await repo.pendingWorkoutResolutions(), isEmpty);
      expect(await repo.workoutConflictReview(id), isNull);
      final workout = (await repo.workout(id))!;
      expect(workout['revision'], 3);
      expect(allSets(workout).first['observation']['actual']['reps'], 7);
      expect(await repo.pendingCount(), 0);
      final row = await db
          .customSelect('SELECT archived_outbox FROM workout_resolutions')
          .getSingle();
      final archived = jsonDecode(row.read<String>('archived_outbox')) as List;
      expect(archived.single['frozen_body'], frozenEdit);
    },
  );

  test(
    'acknowledgement rolls back if the journal cannot be archived',
    () async {
      final review = (await repo.workoutConflictReview(id))!;
      await repo.queueKeepLocal(review);
      final body = (await repo.pendingWorkoutResolutions()).single;
      final receipt = await server.keepLocal(body);
      await db.customStatement("""
      CREATE TRIGGER fail_archive BEFORE DELETE ON outbox
      BEGIN SELECT RAISE(ABORT, 'archive failure'); END
    """);
      await expectLater(
        repo.acknowledgeWorkoutResolution(body, receipt),
        throwsException,
      );
      expect(await repo.pendingWorkoutResolutions(), [body]);
      expect((await repo.workoutConflictReview(id))!.local, review.local);
      expect(await repo.pendingCount(), 1);
      await db.customStatement('DROP TRIGGER fail_archive');
      expect(await repo.acknowledgeWorkoutResolution(body, receipt), true);
      expect(await repo.workoutConflictReview(id), isNull);
    },
  );

  for (final generationChanged in [false, true]) {
    test(
      'stale ${generationChanged ? 'generation' : 'revision'} preserves local branch',
      () async {
        final original = (await repo.workoutConflictReview(id))!;
        await repo.queueKeepLocal(original);
        if (generationChanged) {
          server.generation = repo.newId();
        } else {
          await peer.commit(id, 'complete_session', {});
          await peerSync.synchronize(force: true);
        }
        await sync.synchronize(force: true);
        expect(server.requests, hasLength(1));
        expect(await repo.pendingWorkoutResolutions(), isEmpty);
        final review = (await repo.workoutConflictReview(id))!;
        expect(review.local, original.local);
        expect(
          review.resolutionError,
          generationChanged ? 'generation_conflict' : 'revision_conflict',
        );
        expect(await repo.prepareHead(id), isNull);
        final row = await db
            .customSelect(
              "SELECT frozen_body FROM outbox WHERE state='conflict'",
            )
            .getSingle();
        expect(row.read<String>('frozen_body'), frozenEdit);
        await sync.synchronize(force: true);
        expect(server.requests, hasLength(1));
      },
    );
  }
}
