import 'dart:io';

import 'package:daily_motion/build_features.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/privacy_actions.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/owned_fixture.dart';

Matcher denied(String code) =>
    isA<SyncFailure>().having((error) => error.code, 'code', code);

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'privacy export and erasure preserve isolation and reject stale devices',
    () async {
      HttpSyncTransport transport(String token) {
        final connection = buildFeatures.connect(
          Uri.parse(endpoint!),
          () async => env[token],
          allowLoopbackHttp: true,
        );
        addTearDown(connection.close);
        return connection;
      }

      final server = transport('DM_SYNC_TOKEN');
      final peerServer = transport('DM_SYNC_TOKEN');
      final other = transport('DM_SYNC_TOKEN_B');
      final expiredOtp = transport('DM_SYNC_NONRECENT_TOKEN');
      final owner = (await server.initializeAccount()).ownerId;
      final otherOwner = (await other.initializeAccount()).ownerId;
      await expectLater(
        expiredOtp.requestAccountErasure(),
        throwsA(denied('recent_otp_required')),
      );
      final directory = await Directory.systemTemp.createTemp('privacy-http-');
      addTearDown(
        () => deleteOwnedTemporaryDirectory(directory, 'privacy-http-'),
      );

      ({WorkoutRepository repo, SyncCoordinator sync}) open(
        String file,
        HttpSyncTransport connection,
      ) {
        final db = TrainingDatabase.open(
          File('${directory.path}/$file.sqlite'),
        );
        final repo = WorkoutRepository(db, owner);
        final sync = SyncCoordinator(repo, connection);
        addTearDown(() async {
          await sync.close();
          repo.dispose();
          await db.close();
        });
        return (repo: repo, sync: sync);
      }

      final local = open('primary', server);
      final peer = open('offline-peer', peerServer);
      await local.repo.initialize();
      await peer.repo.initialize();

      Future<String> completeWorkout() async {
        final repo = local.repo;
        final id = await repo.startFoundationWorkout();
        await repo.commit(
          id,
          'record_set',
          recordPayload((await repo.workout(id))!),
        );
        await repo.commit(id, 'complete_session', {});
        return id;
      }

      final erased = await completeWorkout();
      final retained = await completeWorkout();
      await local.repo.saveWorkoutNote(
        erased,
        'Synthetic cloud cue',
        0,
        sync: true,
      );
      await local.repo.saveWorkoutNote(
        retained,
        'Synthetic device-only cue',
        0,
      );
      await local.sync.synchronize(force: true);
      expect(local.sync.status.phase, SyncPhase.synchronized);

      final document = await collectPrivacyExport(
        local.repo,
        local.sync,
        synchronized: true,
      );
      final cloudText = canonicalJson(document['synchronized']);
      final deviceText = canonicalJson(document['device']);
      expect(cloudText, contains('Synthetic cloud cue'));
      expect(cloudText, isNot(contains('Synthetic device-only cue')));
      expect(deviceText, contains('Synthetic device-only cue'));
      expect((await other.exportAccount()).json['owner_id'], otherOwner);
      expect(
        canonicalJson((await other.exportAccount()).json),
        isNot(contains(erased)),
      );

      final position = await server.supersetMe();
      final snapshot = await server.bootstrapSupersets(local.repo.newId());
      await expectLater(
        other.requestWorkoutErasure({
          'mutation_id': local.repo.newId(),
          'installation_id': local.repo.newId(),
          'aggregate_type': 'workout_session',
          'aggregate_id': erased,
          'expected_revision': 3,
          'expected_generation': (await other.supersetMe()).generation,
          'occurred_at': DateTime.now().toUtc().toIso8601String(),
          'confirmation': 'delete_workout',
        }),
        throwsA(denied('revision_conflict')),
      );
      await peer.sync.synchronize(force: true);
      peer.sync.foreground(false);
      final existing = (await peer.repo.workout(erased))!;
      final exercise = (existing['exercises'] as List).first as Json;
      final set = (exercise['sets'] as List).first as Json;
      final setId =
          ((exercise['sets'] as List).last as Json)['set_id'] as String;
      await peer.repo.saveDraft(setId, {'reps': '11'});
      expect(await peer.repo.draft(setId), {'reps': '11'});
      final observed = set['observation'] as Json;
      final stale = copyJson(observed)
        ..remove('occurred_at')
        ..remove('recorded_at');
      (stale['actual'] as Json)['reps'] = 11;
      stale['correction_reason'] = 'Offline correction';
      await peer.repo.correctReviewedSet(erased, stale, observed);
      expect(await peer.repo.pendingCount(), 1);
      await peer.repo.saveWorkoutNote(erased, 'Stale offline cue', 0);

      await eraseReviewedWorkout(
        local.repo,
        local.sync,
        (await local.repo.workout(erased))!,
      );
      expect(await local.repo.workout(erased), isNull);
      expect(await local.repo.workout(retained), isNotNull);
      expect(
        (await server.supersetMe()).erasureEpoch,
        position.erasureEpoch + 1,
      );
      await expectLater(
        server.supersetPage(snapshot.token, 0),
        throwsA(denied('snapshot_expired')),
      );
      peer.sync.foreground(true);
      await peer.sync.synchronize(force: true);
      expect(await peer.repo.workout(erased), isNull);
      expect(await peer.repo.draft(setId), isNull);
      expect(await peer.repo.pendingCount(), 0);
      expect(await peer.repo.workout(retained), isNotNull);
      expect(
        canonicalJson((await server.exportAccount()).json),
        isNot(contains(erased)),
      );

      final fresh = open('fresh-after-erasure', server);
      await fresh.repo.initialize();
      await fresh.sync.synchronize(force: true);
      expect(await fresh.repo.workout(erased), isNull);
      expect(await fresh.repo.workout(retained), isNotNull);

      final retirement = await server.requestAccountErasure();
      expect(retirement.json['status'], 'training_erased');
      expect(retirement.json['provider_identity'], 'operator_pending');
      expect((await server.requestAccountErasure()).json, retirement.json);
      await expectLater(
        server.exportAccount(),
        throwsA(denied('account_inactive')),
      );
      await expectLater(
        server.initializeAccount(),
        throwsA(denied('account_inactive')),
      );
      await peer.sync.synchronize(force: true);
      expect(await peer.repo.remoteDisabled(), isTrue);
      expect((await other.exportAccount()).json['owner_id'], otherOwner);
    },
    skip: endpoint == null,
  );
}
