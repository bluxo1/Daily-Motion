import 'dart:io';

import 'package:daily_motion/build_features.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/features/privacy_actions.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/measured_workout.dart';
import 'support/owned_fixture.dart';

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test('two devices recompute hold and carry progress after correction, undo and erasure', () async {
    final transport = buildFeatures.connect(
      Uri.parse(endpoint!),
      () async => env['DM_SYNC_TOKEN'],
      allowLoopbackHttp: true,
    );
    addTearDown(transport.close);
    final owner = (await transport.initializeAccount()).ownerId;
    final directory = await Directory.systemTemp.createTemp(
      'measured-progress-http-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'measured-progress-http-'),
    );
    Future<({WorkoutRepository repo, SyncCoordinator sync})> open(
      String name,
    ) async {
      final db = TrainingDatabase.open(File('${directory.path}/$name.sqlite'));
      final repo = WorkoutRepository(db, owner);
      final sync = SyncCoordinator(repo, transport);
      addTearDown(() async {
        await sync.close();
        repo.dispose();
        await db.close();
      });
      await repo.initialize();
      return (repo: repo, sync: sync);
    }

    Future<void> synchronize(SyncCoordinator sync) async {
      await sync.synchronize(force: true);
      // Undo publishes a snapshot cutoff. Allow one bounded bootstrap turn.
      if (sync.status.code == 'bootstrap_required') {
        await sync.synchronize(force: true);
      }
      expect(
        sync.status.phase,
        SyncPhase.synchronized,
        reason: sync.status.code,
      );
    }

    final primary = await open('primary');
    final peer = await open('peer');
    final source = await completeMeasuredWorkout(primary.repo);
    expect(await readMeasuredWorkout(peer.repo, source.carry), isNull);
    await synchronize(primary.sync);
    await synchronize(peer.sync);
    expect(
      (await readMeasuredWorkout(
        peer.repo,
        source.hold,
      ))!.measurements.values.single.single.duration,
      (value: '0.750', unit: 'min'),
    );
    expect(
      (await readMeasuredWorkout(
        peer.repo,
        source.carry,
      ))!.measurementRecords.single.source.distance,
      (value: '50.000', unit: 'm'),
    );

    await correctFirstCarry(primary.repo, source.id);
    await synchronize(primary.sync);
    await synchronize(peer.sync);
    final corrected = (await readMeasuredWorkout(peer.repo, source.carry))!;
    expect(corrected.measurements.keys.map((key) => key.unit), ['km', 'm']);
    expect(corrected.measurementRecords.first.source.distance, (
      value: '0.055000',
      unit: 'km',
    ));
    expect(corrected.measurementRecords.first.source.duration, (
      value: '19.50',
      unit: 's',
    ));

    await undoFirstCarry(primary.repo, source.id);
    expect(
      (await readMeasuredWorkout(
        primary.repo,
        source.carry,
      ))!.measurements.keys.single.unit,
      'm',
    );
    expect(
      (await readMeasuredWorkout(peer.repo, source.carry))!.measurements,
      hasLength(2),
    );
    await synchronize(primary.sync);
    await synchronize(peer.sync);
    final undone = (await readMeasuredWorkout(peer.repo, source.carry))!;
    expect(undone.measurementRecords.single.source.distance, (
      value: '40.0',
      unit: 'm',
    ));
    expect(undone.measurementRecords.single.source.workoutId, source.id);

    await eraseReviewedWorkout(
      primary.repo,
      primary.sync,
      (await primary.repo.workout(source.id))!,
    );
    expect(await readMeasuredWorkout(primary.repo, source.carry), isNull);
    await synchronize(peer.sync);
    expect(await readMeasuredWorkout(peer.repo, source.carry), isNull);
    expect(await readMeasuredWorkout(peer.repo, source.hold), isNull);
    final fresh = await open('after-erasure');
    await synchronize(fresh.sync);
    expect(await readMeasuredWorkout(fresh.repo, source.carry), isNull);
    expect(await readMeasuredWorkout(fresh.repo, source.hold), isNull);
  }, skip: endpoint == null);
}
