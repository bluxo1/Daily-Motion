import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/sync_server.dart';

Future<WorkoutController> controller(WorkoutRepository repository) async {
  final container = ProviderContainer(
    overrides: [repositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  await container.read(workoutsProvider.future);
  return container.read(workoutsProvider.notifier);
}

Json firstExercise(Json workout) =>
    (workout['exercises'] as List).first as Json;

Json correctionEntry(String reps) => {
  'execution_status': 'completed',
  'load': '60',
  'unit': 'kg',
  'reps': reps,
  'effort': '',
  'effort_scale': 'rir',
};

Future<List<Map<String, Object?>>> localJournal(TrainingDatabase db) async => [
  for (final row
      in await db.customSelect('SELECT * FROM outbox ORDER BY local_seq').get())
    row.data,
  for (final row
      in await db
          .customSelect('SELECT * FROM local_observations ORDER BY local_seq')
          .get())
    row.data,
];

void main() {
  test('a newer synchronized observation requires review before an offline correction', () async {
    final directory = await Directory.systemTemp.createTemp(
      'reviewed-correction-',
    );
    final server = SyncServer();
    final firstFile = File('${directory.path}/first.sqlite');
    var firstDb = TrainingDatabase.open(firstFile);
    var first = WorkoutRepository(firstDb, testOwner);
    var firstSync = SyncCoordinator(first, server);
    final secondDb = TrainingDatabase.open(
      File('${directory.path}/second.sqlite'),
    );
    final second = WorkoutRepository(secondDb, testOwner);
    final secondSync = SyncCoordinator(second, server);
    addTearDown(() async {
      await firstSync.close();
      await secondSync.close();
      first.dispose();
      second.dispose();
      await firstDb.close();
      await secondDb.close();
      await directory.delete(recursive: true);
    });

    Future<void> reopenFirst() async {
      await firstSync.close();
      first.dispose();
      await firstDb.close();
      firstDb = TrainingDatabase.open(firstFile);
      first = WorkoutRepository(firstDb, testOwner);
      await first.initialize();
      firstSync = SyncCoordinator(first, server);
    }

    await first.initialize();
    await second.initialize();
    final firstEditor = await controller(first);
    final id = await first.startFoundationWorkout();
    await first.commit(
      id,
      'record_set',
      recordPayload((await first.workout(id))!),
    );
    await first.commit(id, 'complete_session', {});
    await firstSync.synchronize(force: true);
    await secondSync.synchronize(force: true);
    expect(await first.pendingCount(), 0);
    final reviewed = (await first.workout(id))!;
    final original = allSets(reviewed).first;
    expect(original['observation']['actual']['reps'], 5);

    final secondEditor = await controller(second);
    final secondReview = (await second.workout(id))!;
    expect(
      await secondEditor.record(
        id,
        firstExercise(secondReview),
        allSets(secondReview).first,
        correctionEntry('6'),
        reason: 'Six reps from the second device',
      ),
      isTrue,
    );
    await secondSync.synchronize(force: true);
    expect(await second.pendingCount(), 0);
    await firstSync.synchronize(force: true);
    final fresh = (await first.workout(id))!;
    final current = allSets(fresh).first;
    expect(current['observation']['actual']['reps'], 6);
    expect(current['observation']['completion_seq'], 1);
    expect(fresh['status'], 'completed');
    final before = await localJournal(firstDb);

    await expectLater(
      firstEditor.record(
        id,
        firstExercise(reviewed),
        original,
        correctionEntry('7'),
        reason: 'Still editing the original observation',
      ),
      throwsA(
        isA<WorkoutValidation>().having(
          (e) => e.message,
          'message',
          contains('changed'),
        ),
      ),
    );
    expect(await first.workout(id), fresh);
    expect(await localJournal(firstDb), before);
    expect(await first.pendingCount(), 0);

    await reopenFirst();
    expect(await first.workout(id), fresh);
    expect(await localJournal(firstDb), before);
    final reopenedEditor = await controller(first);
    final newReview = (await first.workout(id))!;
    expect(
      await reopenedEditor.record(
        id,
        firstExercise(newReview),
        allSets(newReview).first,
        correctionEntry('8'),
        reason: 'Eight reps after reviewing the synchronized correction',
      ),
      isTrue,
    );
    expect(await first.pendingCount(), 1);
    final frozen = (await first.prepareHead(id))!;
    final operation = jsonDecode(frozen) as Json;
    expect(operation['command'], 'correct_set');
    expect(operation['expected_revision'], fresh['revision']);
    expect(
      (operation['payload'] as Json).keys,
      unorderedEquals([
        'session_exercise_id',
        'set_id',
        'execution_status',
        'actual',
        'completion_seq',
        'order_source',
        'correction_reason',
      ]),
    );

    server.failBefore = 'offline';
    await firstSync.synchronize(force: true);
    expect(await first.pendingCount(), 1);
    final firstAttempt = server.pushed.last;
    final serverPosition = server.position;
    await reopenFirst();
    expect(await first.prepareHead(id), frozen);
    expect(
      allSets((await first.workout(id))!)
          .first['observation']['actual']['reps'],
      8,
    );
    await firstSync.synchronize(force: true);
    expect(await first.pendingCount(), 0);
    expect(server.pushed.last, firstAttempt);
    expect(server.position, serverPosition + 1);
    await secondSync.synchronize(force: true);
    final finalWorkout = (await second.workout(id))!;
    expect(finalWorkout['status'], 'completed');
    final finalObservation = allSets(finalWorkout).first['observation'] as Json;
    expect(finalObservation['actual']['reps'], 8);
    expect(finalObservation['completion_seq'], 1);
    expect(
      finalObservation['correction_reason'],
      'Eight reps after reviewing the synchronized correction',
    );
  });
}
