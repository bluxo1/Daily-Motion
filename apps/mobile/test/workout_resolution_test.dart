import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/contract_validation.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'repository_test.dart' show recordPayload;
import 'support/owned_fixture.dart';
import 'support/sync_server.dart';

class ResolutionServer extends SyncServer
    implements WorkoutResolutionTransport {
  final requests = <String>[];
  final results = <String, Json>{};
  bool loseResponse = false;

  @override
  Future<Json> resolveWorkout(String frozenBody) async {
    requests.add(frozenBody);
    final request = jsonDecode(frozenBody) as Json;
    final remote = request['command'] == 'keep_remote';
    final id = remote
        ? request['aggregate_id'] as String
        : (request['local'] as Json)['aggregate_id'] as String;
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
    final chosen = remote ? roots[id]! : request['local'] as Json;
    final copyId = request['copied_workout_id'] as String?;
    if (copyId == null) {
      roots[id] = {...chosen, 'revision': revision + 1};
    } else {
      final copy = copyJson(chosen)
        ..['aggregate_id'] = copyId
        ..['revision'] = 1;
      for (final exercise in (copy['exercises'] as List).cast<Json>()) {
        final exerciseId = const Uuid().v4();
        exercise['session_exercise_id'] = exerciseId;
        for (final set in (exercise['sets'] as List).cast<Json>()) {
          final setId = const Uuid().v4();
          set['set_id'] = setId;
          final observation = set['observation'] as Json?;
          observation?['session_exercise_id'] = exerciseId;
          observation?['set_id'] = setId;
        }
      }
      roots[copyId] = copy;
    }
    minimumPosition = ++position;
    final receipt = results[mutation] = {
      ...base,
      'status': 'accepted',
      'accepted_revision': copyId == null ? revision + 1 : revision,
      if (copyId != null) ...{
        'copied_workout_id': copyId,
        'copied_revision': 1,
      },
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
      final receipt = await server.resolveWorkout(body);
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

  test('Keep remote archives the branch and drafts only after an exact replay receipt', () async {
    final review = (await repo.workoutConflictReview(id))!;
    final draftSet = allSets(review.local).elementAt(1)['set_id'] as String;
    await repo.saveDraft(draftSet, {'reps': '11'});
    await repo.queueConfirmedKeepRemote(review);
    final body = (await repo.pendingWorkoutResolutions()).single;
    final payload = jsonDecode(body) as Json;
    expect(payload['confirmed'], true);
    expect(payload.containsKey('local'), false);
    expect(await repo.workout(id), review.local);
    server.loseResponse = true;
    await sync.synchronize(force: true);
    expect(await repo.workout(id), review.local);
    expect(await db.customSelect('SELECT * FROM drafts').get(), hasLength(1));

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
    expect(await repo.workoutConflictReview(id), isNull);
    final workout = (await repo.workout(id))!;
    expect(workout['revision'], 3);
    expect(allSets(workout).first['observation']['actual']['reps'], 9);
    expect(await db.customSelect('SELECT * FROM drafts').get(), isEmpty);
    final row = await db
        .customSelect('SELECT archived_outbox FROM workout_resolutions')
        .getSingle();
    final archive = jsonDecode(row.read<String>('archived_outbox')) as Json;
    expect(archive['workout'], review.local);
    expect(archive['outbox'].single['frozen_body'], frozenEdit);
    expect(jsonDecode(archive['drafts'].single['values_json']), {'reps': '11'});
  });

  test(
    'stale Keep remote retains local edits and allows a fresh review',
    () async {
      final original = (await repo.workoutConflictReview(id))!;
      await repo.queueConfirmedKeepRemote(original);
      await peer.commit(id, 'complete_session', {});
      await peerSync.synchronize(force: true);
      await sync.synchronize(force: true);
      final refreshed = (await repo.workoutConflictReview(id))!;
      expect(refreshed.local, original.local);
      expect(refreshed.resolutionError, 'revision_conflict');
      expect(refreshed.cloudRevision, 3);
      expect(await repo.pendingCount(), 1);
      await expectLater(
        repo.queueConfirmedKeepRemote(original),
        throwsA(isA<WorkoutValidation>()),
      );
      await repo.queueConfirmedKeepRemote(refreshed);
      await sync.synchronize(force: true);
      expect(await repo.workoutConflictReview(id), isNull);
      expect((await repo.workout(id))!['status'], 'completed');
    },
  );

  test(
    'Save both retries one frozen copy identity across restart and rollback',
    () async {
      final review = (await repo.workoutConflictReview(id))!;
      final draftId = allSets(review.local).elementAt(1)['set_id'] as String;
      await repo.saveDraft(draftId, {'reps': '11'});
      await repo.queueConfirmedSaveBoth(review);
      await repo.queueConfirmedSaveBoth(review);
      final body = (await repo.pendingWorkoutResolutions()).single;
      final request = jsonDecode(body) as Json;
      final copyId = request['copied_workout_id'] as String;
      expect(copyId, isNot(id));
      expect(await repo.workout(copyId), isNull);
      expect(request['expected_revision'], 2);
      expect(request['expected_generation'], testGeneration);

      server.loseResponse = true;
      await sync.synchronize(force: true);
      expect(await repo.workout(id), review.local);
      expect(await repo.draft(draftId), {'reps': '11'});
      expect(server.roots, hasLength(2));

      await sync.close();
      repo.dispose();
      await db.close();
      db = TrainingDatabase.open(file);
      repo = WorkoutRepository(db, testOwner);
      await repo.initialize();
      sync = SyncCoordinator(repo, server);
      expect(await repo.pendingWorkoutResolutions(), [body]);
      await db.customStatement("""
      CREATE TRIGGER fail_save_both BEFORE UPDATE OF has_conflict ON sessions
      WHEN OLD.has_conflict=1 AND NEW.has_conflict=0
      BEGIN SELECT RAISE(ABORT, 'interrupted Save both'); END
    """);
      await sync.synchronize(force: true);

      final authoritativeCopy = (await repo.workout(copyId))!;
      expect(await repo.workout(id), review.local);
      expect(await repo.draft(draftId), {'reps': '11'});
      expect(await repo.pendingWorkoutResolutions(), [body]);
      expect(
        (await db
                .customSelect('SELECT archived_outbox FROM workout_resolutions')
                .getSingle())
            .readNullable<String>('archived_outbox'),
        isNull,
      );

      await db.customStatement('DROP TRIGGER fail_save_both');
      await sync.synchronize(force: true);
      expect(server.requests, [body, body, body]);
      expect(server.roots, hasLength(2));
      expect(await repo.workoutConflictReview(id), isNull);
      expect(await repo.pendingWorkoutResolutions(), isEmpty);
      expect(await repo.pendingCount(), 0);
      final original = (await repo.workout(id))!;
      expect(original['revision'], 2);
      expect(allSets(original).first['observation']['actual']['reps'], 9);
      final copied = (await repo.workout(copyId))!;
      expect(copied, authoritativeCopy);
      expect(copied['revision'], 1);
      expect(copied['conflict'], false);
      final copiedSet = allSets(copied).first;
      expect(copiedSet['observation']['actual']['reps'], 7);
      expect(copiedSet['set_id'], isNot(allSets(original).first['set_id']));
      expect(copiedSet['observation']['set_id'], copiedSet['set_id']);
      final originalExercise = (original['exercises'] as List).first as Json;
      final copiedExercise = (copied['exercises'] as List).first as Json;
      expect(
        copiedExercise['session_exercise_id'],
        isNot(originalExercise['session_exercise_id']),
      );
      expect(
        copiedSet['observation']['session_exercise_id'],
        copiedExercise['session_exercise_id'],
      );
      expect(copiedExercise['variant_id'], originalExercise['variant_id']);
      expect(await repo.draft(draftId), isNull);
      final row = await db
          .customSelect('SELECT archived_outbox FROM workout_resolutions')
          .getSingle();
      final archive = jsonDecode(row.read<String>('archived_outbox')) as Json;
      expect(archive['copied_workout_id'], copyId);
      expect(archive['workout'], review.local);
      expect(archive['outbox'].single['frozen_body'], frozenEdit);
      expect(jsonDecode(archive['drafts'].single['values_json']), {
        'reps': '11',
      });
    },
  );

  test('Save both requires the receipt to match an installed copy', () async {
    final review = (await repo.workoutConflictReview(id))!;
    await repo.queueConfirmedSaveBoth(review);
    final body = (await repo.pendingWorkoutResolutions()).single;
    final receipt = await server.resolveWorkout(body);
    await expectLater(
      repo.acknowledgeWorkoutResolution(body, {
        ...receipt,
        'copied_workout_id': repo.newId(),
      }),
      throwsA(isA<ContractViolation>()),
    );
    await expectLater(
      repo.acknowledgeWorkoutResolution(body, receipt),
      throwsA(
        isA<ContractViolation>().having(
          (error) => error.code,
          'code',
          'bootstrap_required',
        ),
      ),
    );
    expect(await repo.workout(id), review.local);
    expect(await repo.pendingWorkoutResolutions(), [body]);
    expect(await repo.workout(receipt['copied_workout_id'] as String), isNull);
  });

  for (final changedGeneration in [false, true]) {
    test(
      'stale Save both ${changedGeneration ? 'generation' : 'revision'} preserves both branches',
      () async {
        final before = (await repo.workoutConflictReview(id))!;
        await repo.queueConfirmedSaveBoth(before);
        if (changedGeneration) {
          server.generation = repo.newId();
        } else {
          await peer.commit(id, 'complete_session', {});
          await peerSync.synchronize(force: true);
        }
        await sync.synchronize(force: true);
        expect(server.roots, hasLength(1));
        final review = (await repo.workoutConflictReview(id))!;
        expect(review.local, before.local);
        expect(
          review.resolutionError,
          changedGeneration ? 'generation_conflict' : 'revision_conflict',
        );
        expect(await repo.pendingCount(), 1);
        expect(await repo.pendingWorkoutResolutions(), isEmpty);
        await expectLater(
          repo.queueConfirmedSaveBoth(before),
          throwsA(isA<WorkoutValidation>()),
        );
        await repo.queueConfirmedSaveBoth(review);
        await sync.synchronize(force: true);
        expect(server.roots, hasLength(2));
        expect(await repo.workoutConflictReview(id), isNull);
      },
    );
  }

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
