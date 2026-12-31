import 'dart:io';

import 'package:daily_motion/build_features.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/routine.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_presentation.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/owned_fixture.dart';

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test('contract 8 restores measured routine targets and the original workout plan', () async {
    final uri = Uri.parse(endpoint!);
    Future<String?> token() async => env['DM_SYNC_TOKEN'];
    final cloud = buildFeatures.connect(uri, token, allowLoopbackHttp: true);
    final legacy = HttpSyncTransport(
      uri,
      token,
      allowLoopbackHttp: true,
      supersetSyncEnabled: true,
    );
    addTearDown(cloud.close);
    addTearDown(legacy.close);
    expect(cloud.planningContract, 8);
    final owner = (await cloud.initializeAccount()).ownerId;
    expect((await legacy.supersetMe()).json['owner_id'], owner);
    final directory = await Directory.systemTemp.createTemp(
      'measured-routine-http-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'measured-routine-http-'),
    );

    Future<
      ({
        WorkoutRepository repo,
        SyncCoordinator sync,
        Future<void> Function() close,
      })
    >
    open(String file, {String? account, HttpSyncTransport? transport}) async {
      final db = TrainingDatabase.open(File('${directory.path}/$file.sqlite'));
      final repo = WorkoutRepository(db, account ?? owner);
      final sync = SyncCoordinator(repo, transport ?? cloud);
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

    final source = await open('source');
    final repo = source.repo;
    final hold = measuredExercises.first.prescription(
      repo.newId,
      plannedSets: 2,
    );
    final carry = measuredExercises.last.prescription(
      repo.newId,
      plannedSets: 1,
    );
    hold['sets'][0]['planned'] = {
      'rest_seconds': 90,
      'duration': {'value': '0.750000', 'unit': 'min'},
    };
    hold['sets'][1]['planned'] = {
      'rest_seconds': 90,
      'duration': {'value': '45', 'unit': 's'},
    };
    carry['sets'][0]['planned'] = {
      'rest_seconds': 90,
      'distance': {'value': '0.040000', 'unit': 'km'},
    };
    final initial = RoutinePlan(
      name: 'Measured routine',
      exercises: [hold, carry],
      supersets: [
        {
          'exercise_ids': [
            hold['session_exercise_id'],
            carry['session_exercise_id'],
          ],
          'rest_seconds': 75,
        },
      ],
    );
    final routine = repo.newId();
    await repo.saveRoutine(id: routine, expectedRevision: 0, plan: initial);
    final saved = (await repo.routines()).single;
    final session = await repo.startRoutine(
      routineId: routine,
      templateId: saved.templateId,
      attemptId: repo.newId(),
      timezone: 'Asia/Kolkata',
    );
    final sessionExercises =
        ((await repo.workout(session))!['exercises'] as List).cast<Json>();
    Future<void> record(
      int exerciseIndex,
      int slot,
      int order,
      String status,
      Json? actual,
    ) {
      final exercise = sessionExercises[exerciseIndex];
      return repo.commit(session, 'record_measurement', {
        'session_exercise_id': exercise['session_exercise_id'],
        'set_id': exercise['sets'][slot]['set_id'],
        'execution_status': status,
        'actual': actual,
        'completion_seq': order,
        'order_source': 'logged',
      });
    }

    await record(0, 0, 1, 'completed', {
      'load': null,
      'duration': {'value': '46.00', 'unit': 's'},
    });
    await record(0, 1, 2, 'skipped', null);
    await record(1, 0, 3, 'partial', {
      'load': {'value': '12.0', 'unit': 'lb', 'basis': 'per_implement'},
      'distance': {'value': '29.0', 'unit': 'm'},
    });
    await repo.commit(session, 'complete_session', {});
    final revised = initial.json;
    revised['exercises'][0]['sets'][0]['planned']['duration'] = {
      'value': '60',
      'unit': 's',
    };
    await repo.saveRoutine(
      id: routine,
      expectedRevision: saved.localRevision,
      plan: RoutinePlan.fromJson(revised),
    );

    // The old client can still read while the new plan only exists offline.
    final oldSnapshot = await legacy.bootstrapSupersets(repo.newId());
    final expected = [
      'Planned: duration 0.750000 min\nRecorded: completed · duration 46.00 s',
      'Planned: duration 45 s\nRecorded: skipped · No performance recorded',
      'Planned: distance 0.040000 km\nRecorded: partial · 12.0 lb · distance 29.0 m',
    ];
    expect(
      allSets((await repo.workout(session))!).map(historicalSetSummary),
      expected,
    );
    await source.sync.synchronize(force: true);
    expect(
      source.sync.status.phase,
      SyncPhase.synchronized,
      reason: source.sync.status.code,
    );
    for (final read in [
      () => legacy.supersetMe(),
      () => legacy.supersetPage(oldSnapshot.token, 0),
    ]) {
      await expectLater(
        read(),
        throwsA(
          isA<SyncFailure>().having(
            (error) => error.code,
            'code',
            'upgrade_required',
          ),
        ),
      );
    }
    expect((await cloud.initializeAccount()).ownerId, owner);

    final peer = await open('peer');
    await peer.sync.synchronize(force: true);
    expect(
      peer.sync.status.phase,
      SyncPhase.synchronized,
      reason: peer.sync.status.code,
    );
    final restored = (await peer.repo.routines()).single;
    expect(restored.plan.json, revised);
    final workout = (await peer.repo.workout(session))!;
    final sets = allSets(workout).toList();
    expect(workout['status'], 'completed');
    expect(sets[0]['planned']['duration'], {
      'value': '0.750000',
      'unit': 'min',
    });
    expect(sets[2]['planned']['distance'], {'value': '0.040000', 'unit': 'km'});
    expect(sets.map(historicalSetSummary), expected);
    expect(workoutSupersets(workout).single['exercise_ids'], [
      for (final exercise in workout['exercises'])
        exercise['session_exercise_id'],
    ]);
    expect(workout['exercises'][0]['variant_id'], hold['variant_id']);
    expect(workout['exercises'][1]['variant_id'], carry['variant_id']);

    await peer.close();
    final reopened = await open('peer');
    expect(
      allSets((await reopened.repo.workout(session))!)
          .map(historicalSetSummary),
      expected,
    );

    final observed = sets.first['observation'] as Json;
    final correction = copyJson(observed)
      ..remove('occurred_at')
      ..remove('recorded_at')
      ..['correction_reason'] = 'Checked the hold timer';
    correction['actual']['duration'] = {'value': '0.770', 'unit': 'min'};
    await reopened.repo.correctReviewedMeasurement(
      session,
      correction,
      observed,
    );
    await reopened.sync.synchronize(force: true);
    expect(
      reopened.sync.status.phase,
      SyncPhase.synchronized,
      reason: reopened.sync.status.code,
    );
    await source.sync.synchronize(force: true);
    expect(
      source.sync.status.phase,
      SyncPhase.synchronized,
      reason: source.sync.status.code,
    );
    expect(allSets((await repo.workout(session))!).map(historicalSetSummary), [
      'Planned: duration 0.750000 min\nRecorded: completed · duration 0.770 min · corrected: Checked the hold timer',
      ...expected.skip(1),
    ]);

    final otherCloud = buildFeatures.connect(
      uri,
      () async => env['DM_SYNC_TOKEN_B'],
      allowLoopbackHttp: true,
    );
    addTearDown(otherCloud.close);
    final otherOwner = (await otherCloud.initializeAccount()).ownerId;
    expect(otherOwner, isNot(owner));
    final other = await open(
      'other',
      account: otherOwner,
      transport: otherCloud,
    );
    await other.sync.synchronize(force: true);
    expect(
      other.sync.status.phase,
      SyncPhase.synchronized,
      reason: other.sync.status.code,
    );
    expect(await other.repo.workout(session), isNull);
    expect(await other.repo.routines(), isEmpty);

    if (showcaseBuild) {
      final uninvited = buildFeatures.connect(
        uri,
        () async => env['DM_SYNC_TOKEN_RETIRE'],
        allowLoopbackHttp: true,
      );
      addTearDown(uninvited.close);
      await expectLater(
        uninvited.initializeAccount(),
        throwsA(
          isA<SyncFailure>().having(
            (error) => error.code,
            'code',
            'showcase_access_denied',
          ),
        ),
      );
    }
  }, skip: endpoint == null);
}
