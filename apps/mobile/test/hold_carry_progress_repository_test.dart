import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/features/privacy_actions.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/measured_workout.dart';
import 'support/owned_fixture.dart';
import 'support/sync_server.dart' show testOwner;

void main() {
  test('SQLite reopen restores offline progress after correction, undo and erasure', () async {
    final directory = await Directory.systemTemp.createTemp(
      'measured-progress-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'measured-progress-'),
    );
    final file = File('${directory.path}/progress.sqlite');
    var db = TrainingDatabase.open(file);
    var repository = WorkoutRepository(db, testOwner);
    addTearDown(() async {
      repository.dispose();
      await db.close();
    });
    await repository.initialize();
    final source = await completeMeasuredWorkout(repository);
    final before = (await readMeasuredWorkout(repository, source.carry))!;
    expect(before.measurementRecords.single.source.distance, (
      value: '50.000',
      unit: 'm',
    ));
    await correctFirstCarry(repository, source.id);

    repository.dispose();
    await db.close();
    db = TrainingDatabase.open(file);
    repository = WorkoutRepository(db, testOwner);
    await repository.initialize();
    final after = (await readMeasuredWorkout(repository, source.carry))!;
    expect(after.measurementRecords.map((r) => r.source.distance), [
      (value: '0.055000', unit: 'km'),
      (value: '40.0', unit: 'm'),
    ]);
    expect(
      after.measurementRecords.first.source.correctionReason,
      'Reviewed distance and unit',
    );
    await undoFirstCarry(repository, source.id);
    final undone = (await readMeasuredWorkout(repository, source.carry))!;
    expect(undone.measurementRecords.single.source.distance, (
      value: '40.0',
      unit: 'm',
    ));
    expect(
      (await readMeasuredWorkout(
        repository,
        source.hold,
      ))!.measurementRecords.single.source.duration,
      (value: '0.750', unit: 'min'),
    );

    await eraseReviewedWorkout(
      repository,
      null,
      (await repository.workout(source.id))!,
    );
    expect(await readMeasuredWorkout(repository, source.carry), isNull);
    expect(await readMeasuredWorkout(repository, source.hold), isNull);
    expect(await repository.pendingCount(), 0);
  });
}
