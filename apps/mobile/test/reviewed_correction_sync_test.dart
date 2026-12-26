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
import 'support/owned_fixture.dart';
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
  for (final wasFrozen in [false, true]) {
    test(
      'known stale correction ${wasFrozen ? 'replays frozen bytes' : 'stays off the wire'}',
      () async {
        final directory = await Directory.systemTemp.createTemp('stale-head-');
        addTearDown(
          () => deleteOwnedTemporaryDirectory(directory, 'stale-head-'),
        );
        final file = File('${directory.path}/device.sqlite');
        var db = TrainingDatabase.open(file);
        var repository = WorkoutRepository(db, testOwner);
        final peerDb = TrainingDatabase.open(
          File('${directory.path}/peer.sqlite'),
        );
        final peer = WorkoutRepository(peerDb, testOwner);
        final server = SyncServer();
        var sync = SyncCoordinator(repository, server);
        final peerSync = SyncCoordinator(peer, server);
        addTearDown(() async {
          await sync.close();
          await peerSync.close();
          repository.dispose();
          peer.dispose();
          await db.close();
          await peerDb.close();
        });
        await repository.initialize();
        await peer.initialize();
        final id = await repository.startFoundationWorkout();
        await repository.commit(
          id,
          'record_set',
          recordPayload((await repository.workout(id))!),
        );
        await repository.commit(id, 'complete_session', {});
        await sync.synchronize();
        await peerSync.synchronize();

        Future<void> correct(WorkoutRepository target, int reps) async {
          final workout = (await target.workout(id))!;
          final original = allSets(workout).first['observation'] as Json;
          await target.correctReviewedSet(id, {
            ...recordPayload(workout, reps: reps),
            'completion_seq': original['completion_seq'],
            'correction_reason': 'Recounted the set',
          }, original);
        }

        await correct(repository, 7);
        final frozen = wasFrozen ? (await repository.prepareHead(id))! : null;
        Future<Json> correctionRow() async =>
            (await db
                    .customSelect(
                      "SELECT * FROM outbox WHERE json_extract(operation,'\$.command')='correct_set'",
                    )
                    .getSingle())
                .data;
        final queued = await correctionRow();
        expect(queued['frozen_body'], frozen);
        expect(queued['attempt_count'], 0);
        final independent = await repository.startFoundationWorkout();
        await correct(peer, 9);
        await peerSync.synchronize();
        final uploadsBefore = server.pushed.length;
        await sync.synchronize();

        List<Json> uploaded() => [
          for (final batch in server.pushed.skip(uploadsBefore))
            ...(jsonDecode(batch)['operations'] as List).cast<Json>(),
        ];
        expect(
          uploaded().map((op) => op['aggregate_id']),
          unorderedEquals([independent, if (wasFrozen) id]),
        );
        if (wasFrozen) {
          expect(
            canonicalJson(
              uploaded().singleWhere((op) => op['aggregate_id'] == id),
            ),
            frozen,
          );
        }
        final conflict = await correctionRow();
        expect(conflict['state'], 'conflict');
        expect(conflict['last_error'], 'revision_conflict');
        expect(conflict['operation'], queued['operation']);
        expect(conflict['frozen_body'], frozen);
        expect(conflict['attempt_count'], wasFrozen ? 1 : 0);
        expect(server.roots[independent]!['revision'], 1);

        final uploadCount = server.pushed.length;
        await sync.close();
        repository.dispose();
        await db.close();
        db = TrainingDatabase.open(file);
        repository = WorkoutRepository(db, testOwner);
        await repository.initialize();
        sync = SyncCoordinator(repository, server);
        await sync.synchronize(force: true);
        expect(server.pushed, hasLength(uploadCount));
        expect(await correctionRow(), conflict);
        final local = (await repository.workout(id))!;
        expect(local['conflict'], isTrue);
        expect(allSets(local).first['observation']['actual']['reps'], 7);
        expect(
          allSets(server.roots[id]!).first['observation']['actual']['reps'],
          9,
        );
      },
    );
  }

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
