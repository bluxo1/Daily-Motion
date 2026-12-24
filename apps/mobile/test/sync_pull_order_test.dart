import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show fixture, recordPayload;
import 'support/owned_fixture.dart';
import 'support/sync_server.dart';

/// Use the contract-3 workout subset of the mixed feed. The test starts from
/// an installed cursor and exercises pull and push, with live HTTP covered by
/// the separate connected suites.
class _MixedFeed extends SyncServer implements RoutineSyncTransport {
  @override
  bool get routineSyncEnabled => true;

  @override
  Future<MeResponse3Dto> routineMe() async => MeResponse3Dto.fromJson({
    ...(await super.me()).json,
    'schema_version': 3,
  });

  @override
  Future<PullResponse3Dto> pullRoutines(String? cursor) async =>
      PullResponse3Dto.fromJson({
        ...(await super.pull(cursor)).json,
        'schema_version': 3,
      });

  @override
  Future<PushResponse3Dto> pushRoutines(String frozenBatch) async {
    final request = PushRequest3Dto.fromJson(jsonDecode(frozenBatch) as Json);
    final result = await super.push(
      canonicalJson({...request.json, 'schema_version': 1}),
    );
    return PushResponse3Dto.fromJson({...result.json, 'schema_version': 3});
  }

  @override
  Future<BootstrapManifest3Dto> bootstrapRoutines(String installation) =>
      throw StateError('An installed cursor should not require bootstrap.');

  @override
  Future<SnapshotPage3Dto> routinePage(String token, int index) =>
      throw StateError('An installed cursor should not require bootstrap.');

  @override
  Future<MeResponse3Dto> validateRoutineSnapshot(String token) =>
      throw StateError('An installed cursor should not require bootstrap.');
}

Json _correction(Json workout, int reps) => {
  ...recordPayload(workout, reps: reps),
  'completion_seq': allSets(workout).first['observation']['completion_seq'],
  'correction_reason': 'Reviewed actual repetitions',
};

void main() {
  for (final mixed in [false, true]) {
    test(
      '${mixed ? 'mixed' : 'workout'} sync catches up before upload even after an offline restart',
      () async {
        final directory = await Directory.systemTemp.createTemp('pull-order-');
        addTearDown(
          () => deleteOwnedTemporaryDirectory(directory, 'pull-order-'),
        );
        final file = File('${directory.path}/owner.sqlite');
        var db = TrainingDatabase.open(file);
        var repo = WorkoutRepository(db, testOwner);
        final server = mixed ? _MixedFeed() : SyncServer();
        SyncCoordinator newCoordinator() =>
            SyncCoordinator(repo, server, jitter: () => 0.5);
        var sync = newCoordinator();
        addTearDown(() async {
          await sync.close();
          repo.dispose();
          await db.close();
        });
        await repo.initialize();
        if (server is _MixedFeed) {
          await repo.installRoutinePull(
            await server.pullRoutines(null),
            requestedCursor: null,
          );
        } else {
          await repo.installPull(
            await server.pull(null),
            requestedCursor: null,
          );
        }

        final shared = await repo.startFoundationWorkout();
        await repo.commit(
          shared,
          'record_set',
          recordPayload((await repo.workout(shared))!),
        );
        await repo.commit(shared, 'complete_session', {});
        await sync.synchronize(force: true);
        expect(await repo.pendingCount(), 0);
        final start = server.position;

        final reviewed = (await repo.workout(shared))!;
        await repo.correctReviewedSet(
          shared,
          _correction(reviewed, 7),
          allSets(reviewed).first['observation'] as Json,
        );
        final frozen = (await repo.prepareHead(shared))!;
        final mutation = (jsonDecode(frozen) as Json)['mutation_id'] as String;
        final independent = await repo.startFoundationWorkout();

        Future<void> remote(String id, String command, Json payload) async {
          final operation = {
            'mutation_id': repo.newId(),
            'installation_id': repo.newId(),
            'aggregate_type': 'workout_session',
            'aggregate_id': id,
            'expected_revision': server.roots[id]?['revision'] ?? 0,
            'command': command,
            'occurred_at': '2026-12-20T07:00:00Z',
            'recorded_at': '2026-12-20T07:00:00Z',
            'payload': payload,
          };
          final result = await server.push(
            canonicalJson({
              'schema_version': 1,
              'operations': [operation],
            }),
          );
          expect(result.results.single['status'], 'accepted');
        }

        final remoteWorkout = repo.newId();
        await remote(
          remoteWorkout,
          'create_session',
          fixture()['payload'] as Json,
        );
        await remote(
          remoteWorkout,
          'record_set',
          recordPayload(server.roots[remoteWorkout]!),
        );
        for (var reps = 1; reps <= 98; reps++) {
          await remote(
            remoteWorkout,
            'correct_set',
            _correction(server.roots[remoteWorkout]!, reps),
          );
        }
        await remote(
          shared,
          'correct_set',
          _correction(server.roots[shared]!, 9),
        );
        final caughtUp = server.position;
        expect(caughtUp - start, 101);
        server.limit = 1;

        final uploadPositions = <int>[];
        await repo.recordSyncFailure('authentication_required');
        var offline = true;
        server.before = (method) async {
          final position = (await repo.syncMetadata())['position'] as int;
          if (method == 'push') uploadPositions.add(position);
          if (method == 'pull' && offline && position == caughtUp - 1) {
            throw const SyncFailure('offline', retryable: true);
          }
        };

        await sync.synchronize(force: true);
        expect(uploadPositions, isEmpty);
        expect(sync.status.phase, SyncPhase.pending);
        expect((await repo.syncMetadata())['position'], caughtUp - 1);
        expect(await repo.pendingCount(), 2);
        await sync.close();
        repo.dispose();
        await db.close();

        db = TrainingDatabase.open(file);
        repo = WorkoutRepository(db, testOwner);
        sync = newCoordinator();
        await repo.initialize();
        expect((await repo.syncMetadata())['position'], caughtUp - 1);
        expect(await repo.prepareHead(shared), frozen);

        offline = false;
        await sync.synchronize(force: true);
        expect(uploadPositions, isNotEmpty);
        expect(uploadPositions, everyElement(greaterThanOrEqualTo(caughtUp)));
        expect(server.roots[independent]!['revision'], 1);
        expect(await repo.pendingCount(), 1);
        expect(sync.status.phase, SyncPhase.attention);
        final local = (await repo.workout(shared))!;
        expect(local['conflict'], isTrue);
        expect(allSets(local).first['observation']['actual']['reps'], 7);
        expect(
          allSets(server.roots[shared]!).first['observation']['actual']['reps'],
          9,
        );
        final row = await db
            .customSelect(
              'SELECT frozen_body,state FROM outbox WHERE mutation_id=?',
              variables: [Variable(mutation)],
            )
            .getSingle();
        expect(row.read<String>('frozen_body'), frozen);
        expect(row.read<String>('state'), 'conflict');
      },
    );
  }
}
