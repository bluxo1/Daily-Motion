import 'dart:io';

import 'package:daily_motion/build_features.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/routine.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/owned_fixture.dart';

typedef Installation = ({
  WorkoutRepository repo,
  SyncCoordinator sync,
  Future<void> Function() close,
});

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'offline routine deletion survives restart and retires stale peers',
    () async {
      final uri = Uri.parse(endpoint!);
      Future<String?> token() async => env['DM_SYNC_TOKEN'];
      final transport = buildFeatures.connect(
        uri,
        token,
        allowLoopbackHttp: true,
      );
      final legacy = HttpSyncTransport(
        uri,
        token,
        allowLoopbackHttp: true,
        supersetSyncEnabled: true,
        measuredRoutineSyncEnabled: true,
      );
      addTearDown(transport.close);
      addTearDown(legacy.close);
      expect(transport.planningContract, 9);
      final owner = (await transport.initializeAccount()).ownerId;

      final directory = await Directory.systemTemp.createTemp(
        'routine-deletion-http-',
      );
      addTearDown(
        () =>
            deleteOwnedTemporaryDirectory(directory, 'routine-deletion-http-'),
      );
      Future<Installation> open(String file) async {
        final db = TrainingDatabase.open(
          File('${directory.path}/$file.sqlite'),
        );
        final repo = WorkoutRepository(db, owner);
        final sync = SyncCoordinator(repo, transport);
        var closed = false;
        Future<void> close() async {
          if (closed) return;
          closed = true;
          await sync.close();
          repo.dispose();
          await db.close();
        }

        addTearDown(close);
        await repo.initialize();
        return (repo: repo, sync: sync, close: close);
      }

      Future<void> synchronize(
        String step,
        Installation installation, {
        SyncPhase phase = SyncPhase.synchronized,
      }) async {
        await installation.sync.synchronize(force: true);
        if (installation.sync.status.code == 'bootstrap_required') {
          await installation.sync.synchronize(force: true);
        }
        expect(
          installation.sync.status.phase,
          phase,
          reason: "$step (${installation.sync.status.code})",
        );
      }

      final source = await open('source');
      final hold = measuredExercises.first.prescription(
        source.repo.newId,
        plannedSets: 1,
      );
      hold['sets'][0]['planned'] = {
        'rest_seconds': 90,
        'duration': {'value': '0.750', 'unit': 'min'},
      };
      final routine = await source.repo.saveRoutine(
        id: source.repo.newId(),
        expectedRevision: 0,
        plan: RoutinePlan(name: 'Original hold', exercises: [hold]),
      );
      await synchronize('publish routine', source);
      expect((await legacy.supersetMe()).json['owner_id'], owner);
      final peer = await open('peer');
      await synchronize('initial peer bootstrap', peer);

      final attempt = source.repo.newId();
      final workout = await source.repo.startRoutine(
        routineId: routine.id,
        templateId: routine.templateId,
        attemptId: attempt,
        timezone: 'UTC',
      );
      final original = (await source.repo.workout(workout))!;
      final current = (await source.repo.routines()).single;
      await source.repo.deleteRoutine(current);
      expect(await source.repo.routines(), isEmpty);
      expect(await source.repo.routineDeletionPendingCount(), 1);
      final frozen = await source.repo.prepareRoutineHead(
        routine.id,
        routineDeletion: true,
      );
      expect(frozen, isNotNull);
      await source.close();
      final reopened = await open('source');
      expect(await reopened.repo.routines(), isEmpty);
      expect(
        await reopened.repo.prepareRoutineHead(
          routine.id,
          routineDeletion: true,
        ),
        frozen,
      );
      expect(
        allSets((await reopened.repo.workout(workout))!).single['planned'],
        allSets(original).single['planned'],
      );

      final peerPlan = (await peer.repo.routines()).single;
      await peer.repo.saveRoutine(
        id: routine.id,
        expectedRevision: peerPlan.localRevision,
        plan: RoutinePlan.fromJson(
          peerPlan.plan.json..['name'] = 'Peer version',
        ),
      );
      await synchronize('publish concurrent edit', peer);
      await synchronize(
        'review conflict',
        reopened,
        phase: SyncPhase.attention,
      );
      final conflict = (await reopened.repo.routineDeletionDetails(
        routine.id,
      ))!;
      expect(conflict['status'], 'conflict');
      expect(conflict['name'], 'Peer version');
      expect((await reopened.repo.routines()).single.plan.name, 'Peer version');
      await reopened.repo.reviewRoutineDeletion(
        routine.id,
        conflict,
        deleteLatest: true,
      );
      expect(await reopened.repo.routines(), isEmpty);
      await synchronize('accept reviewed deletion', reopened);

      final stale = (await peer.repo.routines()).single;
      await peer.repo.saveRoutine(
        id: routine.id,
        expectedRevision: stale.localRevision,
        plan: RoutinePlan.fromJson(
          stale.plan.json..['name'] = 'Stale pending edit',
        ),
      );
      await synchronize('retire peer edit', peer);
      expect(await peer.repo.routine(routine.id), isNull);
      expect(await peer.repo.routinePendingCount(), 0);
      expect(await reopened.repo.routineDeletionPendingCount(), 0);
      expect(
        await reopened.repo.startRoutine(
          routineId: routine.id,
          templateId: routine.templateId,
          attemptId: attempt,
          timezone: 'UTC',
        ),
        workout,
      );

      final restored = (await peer.repo.workout(workout))!;
      expect(restored['status'], 'active');
      final item = allSets(restored).single;
      expect(item['planned']['duration'], {'value': '0.750', 'unit': 'min'});
      await reopened.repo.commit(workout, 'record_measurement', {
        'session_exercise_id': restored['exercises'][0]['session_exercise_id'],
        'set_id': item['set_id'],
        'execution_status': 'completed',
        'actual': {
          'load': null,
          'duration': {'value': '46', 'unit': 's'},
        },
        'completion_seq': 1,
        'order_source': 'logged',
      });
      await reopened.repo.commit(workout, 'complete_session', {});
      await synchronize('finish recovered workout', reopened);

      final fresh = await open('fresh');
      await synchronize('restore history on a fresh install', fresh);
      expect(await fresh.repo.routines(), isEmpty);
      expect((await fresh.repo.workout(workout))!['status'], 'completed');
      expect(
        allSets((await fresh.repo.workout(workout))!)
            .single['observation']['actual']['duration'],
        {'value': '46', 'unit': 's'},
      );
      await expectLater(
        legacy.supersetMe(),
        throwsA(
          isA<SyncFailure>().having(
            (error) => error.code,
            'code',
            'upgrade_required',
          ),
        ),
      );
    },
    skip: endpoint == null,
  );

  test('routine deletion is excluded from release builds', () {
    const flags = BuildFeatures(
      release: true,
      showcase: true,
      routineDeletionRequested: true,
    );
    expect(flags.routineDeletion, isFalse);
    expect(flags.routines, isFalse);
  });
}
