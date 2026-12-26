import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/owned_fixture.dart';
import 'support/sync_server.dart';

void main() {
  late File file;
  late TrainingDatabase db;
  late WorkoutRepository repo;

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('conflict-review-');
    file = File('${directory.path}/owner.sqlite');
    db = TrainingDatabase.open(file);
    repo = WorkoutRepository(db, testOwner);
    addTearDown(() async {
      repo.dispose();
      await db.close();
      await deleteOwnedTemporaryDirectory(directory, 'conflict-review-');
    });
    await repo.initialize();
  });

  test(
    'conflict review retains both saved versions and their frozen outbox',
    () async {
      final server = SyncServer();
      final id = await repo.startFoundationWorkout();
      await repo.commit(
        id,
        'record_set',
        recordPayload((await repo.workout(id))!),
      );
      final sync = SyncCoordinator(repo, server);
      try {
        await sync.synchronize(force: true);
        await repo.commit(
          id,
          'record_set',
          recordPayload((await repo.workout(id))!, index: 1, reps: 7),
        );
        final frozen = (await repo.prepareHead(id))!;
        final payload = recordPayload(server.roots[id]!, index: 1, reps: 9);
        final result = await server.push(
          canonicalJson({
            'schema_version': 1,
            'operations': [
              {
                'mutation_id': repo.newId(),
                'installation_id': repo.newId(),
                'aggregate_type': 'workout_session',
                'aggregate_id': id,
                'expected_revision': 2,
                'command': 'record_set',
                'occurred_at': '2026-10-13T07:00:00Z',
                'recorded_at': '2026-10-13T07:00:00Z',
                'payload': payload,
              },
            ],
          }),
        );
        expect(result.results.single['status'], 'accepted');
        await sync.synchronize(force: true);
        expect(sync.status.phase, SyncPhase.attention);
        expect(
          (await db
                  .customSelect(
                    "SELECT frozen_body FROM outbox WHERE state='conflict'",
                  )
                  .getSingle())
              .read<String>('frozen_body'),
          frozen,
        );
      } finally {
        await sync.close();
      }
      final metadata = await repo.syncMetadata();
      final local = await repo.workout(id);
      final pending = await repo.pendingCount();
      Future<List<Json>> outbox() async => [
        for (final row
            in await db
                .customSelect('SELECT * FROM outbox ORDER BY local_seq')
                .get())
          row.data,
      ];
      final queued = await outbox();
      repo.dispose();
      await db.close();
      db = TrainingDatabase.open(file);
      repo = WorkoutRepository(db, testOwner);
      await repo.initialize();

      final review = (await repo.workoutConflictReview(id))!;
      expect(review.local, local);
      expect(review.cloudRevision, 3);
      expect(
        allSets(review.local).elementAt(1)['observation']['actual']['reps'],
        7,
      );
      expect(
        allSets(review.cloud!).elementAt(1)['observation']['actual']['reps'],
        9,
      );
      expect(await repo.workout(id), local);
      expect(await repo.syncMetadata(), metadata);
      expect(await repo.pendingCount(), pending);
      expect(await outbox(), queued);

      final wrongOwner = WorkoutRepository(db, repo.newId());
      try {
        await expectLater(
          wrongOwner.workoutConflictReview(id),
          throwsA(isA<WorkoutValidation>()),
        );
      } finally {
        wrongOwner.dispose();
      }
      await repo.signOut();
      await expectLater(
        repo.workoutConflictReview(id),
        throwsA(isA<WorkoutValidation>()),
      );
      await repo.unlockVerifiedOwner(testOwner);
      final unlocked = (await repo.workoutConflictReview(id))!;
      expect(unlocked.local, review.local);
      expect(unlocked.cloud, review.cloud);
      expect(unlocked.cloudRevision, review.cloudRevision);

      server.erase(id);
      final retirement = SyncCoordinator(repo, server);
      try {
        await retirement.synchronize(force: true);
        expect(await repo.workoutConflictReview(id), isNull);
      } finally {
        await retirement.close();
      }
    },
  );

  test(
    'a rejected creation exposes the saved workout without a cloud shadow',
    () async {
      final id = await repo.startFoundationWorkout();
      expect(await repo.workoutConflictReview(repo.newId()), isNull);
      expect(await repo.workoutConflictReview(id), isNull);
      final operation = jsonDecode((await repo.prepareHead(id))!) as Json;
      await repo.acknowledge({
        'mutation_id': operation['mutation_id'],
        'aggregate_id': id,
        'status': 'rejected',
        'error': {'code': 'invalid_transition', 'retryable': false},
      });
      final review = (await repo.workoutConflictReview(id))!;
      expect(review.local, await repo.workout(id));
      expect(review.cloud, isNull);
      expect(review.cloudRevision, isNull);

      await repo.disableRemoteAccount();
      await expectLater(
        repo.workoutConflictReview(id),
        throwsA(isA<WorkoutValidation>()),
      );
    },
  );
}
