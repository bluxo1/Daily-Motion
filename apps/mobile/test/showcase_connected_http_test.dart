import 'dart:io';

import 'package:daily_motion/build_features.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/exercise_history.dart';
import 'package:daily_motion/domain/measured_progress.dart';
import 'package:daily_motion/domain/routine.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_presentation.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';

import 'supersets_test.dart' show groupedPlan, recordGroupMember;
import 'support/owned_fixture.dart';

Matcher denied(String code) =>
    isA<SyncFailure>().having((failure) => failure.code, 'code', code);

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test('showcase owner finishes offline and restores history, progress and private data', () async {
    expect(showcaseBuild, isTrue);
    HttpSyncTransport connect(String token) {
      final transport = buildFeatures.connect(
        Uri.parse(endpoint!),
        () async => env[token],
        allowLoopbackHttp: true,
      );
      addTearDown(transport.close);
      return transport;
    }

    final cloud = connect('DM_SYNC_TOKEN_B');
    final other = connect('DM_SYNC_TOKEN');
    final uninvited = connect('DM_SYNC_TOKEN_RETIRE');
    final expired = connect('DM_SYNC_EXPIRED_TOKEN');
    await expectLater(
      uninvited.initializeAccount(),
      throwsA(denied('showcase_access_denied')),
    );
    await expectLater(
      uninvited.supersetMe(),
      throwsA(denied('showcase_access_denied')),
    );
    await expectLater(
      expired.supersetMe(),
      throwsA(denied('invalid_credentials')),
    );
    final owner = (await cloud.initializeAccount()).ownerId;
    expect(owner, env['DM_SYNC_OWNER_B']);
    expect((await cloud.me()).schemaVersion, 1);

    final directory = await Directory.systemTemp.createTemp(
      'showcase-journey-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'showcase-journey-'),
    );
    final localFile = File('${directory.path}/local.sqlite');
    var db = TrainingDatabase.open(localFile);
    var local = WorkoutRepository(db, owner);
    var sync = SyncCoordinator(local, cloud, accountPreferencesEnabled: true);
    addTearDown(() async {
      await sync.close();
      local.dispose();
      await db.close();
    });

    await local.initialize();
    await local.requirePreferenceDiscovery();
    await sync.synchronize(force: true);
    final prefs = await local.accountPreferences();
    expect(prefs.setupRequired, isTrue);
    sync.foreground(false);
    await local.queueAccountPreferences(
      reviewed: prefs.cloud!,
      skip: false,
      unit: 'lb',
      focus: 'strength',
      effortScale: 'rpe',
    );

    final routine = await local.saveRoutine(
      id: local.newId(),
      expectedRevision: 0,
      plan: groupedPlan(),
    );
    final id = await local.startRoutine(
      routineId: routine.id,
      templateId: routine.templateId,
      attemptId: local.newId(),
      timezone: 'UTC',
    );
    final frozen = await local.prepareHead(id, supersets: true);
    final plank = measuredExercises.first.prescription(local.newId);
    final carry = measuredExercises.last.prescription(local.newId);
    for (final exercise in [plank, carry]) {
      await local.editActiveWorkout(
        id,
        (await local.workout(id))!['local_seq'] as int,
        'add_measured_exercise',
        {'exercise': exercise},
      );
    }
    for (final index in [0, 1]) {
      await local.commit(
        id,
        'record_set',
        recordGroupMember((await local.workout(id))!, index),
      );
    }
    final duration = {'value': '45', 'unit': 's'};
    final distance = {'value': '35', 'unit': 'm'};
    Future<void> observe(Json exercise, int sequence, Json actual) =>
        local.commit(id, 'record_measurement', {
          'session_exercise_id': exercise['session_exercise_id'],
          'set_id': exercise['sets'][0]['set_id'],
          'execution_status': 'completed',
          'actual': actual,
          'completion_seq': sequence,
          'order_source': 'logged',
        });
    await observe(plank, 3, {'load': null, 'duration': duration});
    await observe(carry, 4, {
      'load': {'value': '45', 'unit': 'lb', 'basis': 'per_implement'},
      'distance': distance,
    });
    await local.commit(id, 'complete_session', {});
    await local.saveWorkoutNote(id, 'Synthetic showcase cue', 0, sync: true);
    expect((await local.readWorkoutNote(id)).enabled, isTrue);

    await sync.close();
    local.dispose();
    await db.close();
    db = TrainingDatabase.open(localFile);
    local = WorkoutRepository(db, owner);
    sync = SyncCoordinator(local, cloud, accountPreferencesEnabled: true);
    await local.initialize();
    expect(
      historicalWorkouts(await local.workouts()).single['aggregate_id'],
      id,
    );
    expect(await local.prepareHead(id, supersets: true), frozen);
    final restoredNote = await local.readWorkoutNote(id);
    expect(restoredNote.enabled, isTrue);
    expect(restoredNote.body, 'Synthetic showcase cue');

    await sync.synchronize(force: true);
    expect(sync.status.phase, SyncPhase.synchronized);
    expect(await local.pendingCount(), 0);
    // Use the other admitted owner with the same transport capabilities.
    await other.initializeAccount();
    expect((await other.pullSupersets(null)).changes, isEmpty);
    await expectLater(
      other.workoutNote(id),
      throwsA(denied('workout_note_unavailable')),
    );
    await expectLater(cloud.me(), throwsA(denied('upgrade_required')));
    await expectLater(
      cloud.measurementMe(),
      throwsA(denied('upgrade_required')),
    );

    final peerDb = TrainingDatabase.open(File('${directory.path}/peer.sqlite'));
    final peer = WorkoutRepository(peerDb, owner);
    final peerSync = SyncCoordinator(
      peer,
      connect('DM_SYNC_TOKEN_B'),
      accountPreferencesEnabled: true,
    );
    addTearDown(() async {
      await peerSync.close();
      peer.dispose();
      await peerDb.close();
    });
    await peer.initialize();
    peerSync.watchWorkoutNote(id);
    await peerSync.synchronize(force: true);
    expect(peerSync.status.phase, SyncPhase.synchronized);
    expect((await peer.effectiveEntryPreferences()).unit, 'lb');
    expect((await peer.readWorkoutNote(id)).body, 'Synthetic showcase cue');
    final completed = historicalWorkouts(await peer.workouts()).single;
    expect(completed['aggregate_id'], id);
    expect(completed['status'], 'completed');
    expect(workoutSupersets(completed), hasLength(1));
    final observations = allSets(completed)
        .where((set) => set['observation'] != null)
        .map((set) => set['observation']['actual'] as Json);
    expect(
      observations.any(
        (actual) =>
            canonicalJson(actual['duration']) == canonicalJson(duration),
      ),
      isTrue,
    );
    expect(
      observations.any(
        (actual) =>
            canonicalJson(actual['distance']) == canonicalJson(distance),
      ),
      isTrue,
    );
    expect(
      buildExerciseHistory([completed]).exercises
          .expand((history) => buildMeasuredProgress(history).repetitions),
      isNotEmpty,
    );

    final cloudPlan = RoutinePlan.fromJson(
      routine.plan.json..['name'] = 'Cloud edit',
    );
    final localPlan = RoutinePlan.fromJson(
      routine.plan.json..['name'] = 'Offline edit',
    );
    await local.saveRoutine(
      id: routine.id,
      expectedRevision: (await local.routine(routine.id))!.localRevision,
      plan: cloudPlan,
    );
    await peer.saveRoutine(
      id: routine.id,
      expectedRevision: (await peer.routine(routine.id))!.localRevision,
      plan: localPlan,
    );
    await sync.synchronize(force: true);
    await peerSync.synchronize(force: true);
    final review = (await peer.routineConflictReview(routine.id))!;
    final copy = (await peer.resolveRoutineConflict(
      review,
      RoutineResolutionChoice.saveBoth,
    ))!;
    await peerSync.synchronize(force: true);
    await sync.synchronize(force: true);
    expect((await local.routine(routine.id))!.plan.json, cloudPlan.json);
    expect((await local.routine(copy))!.plan.json, localPlan.json);
    expect(historicalWorkouts(await peer.workouts()).single, completed);
  }, skip: endpoint == null);
}
