import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/exercise_history.dart';
import 'package:daily_motion/domain/measured_progress.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/sync_provider.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart'
    show acknowledgeHead, create, fixture, owner, recordPayload;
import 'support/catalog_ui.dart';
import 'support/owned_fixture.dart';

Future<String> completeTwoSets(WorkoutRepository repository) async {
  final id = await create(repository);
  final before = (await repository.workout(id))!;
  final best = recordPayload(before, reps: 9);
  best['actual']['load']['value'] = '80';
  await repository.commit(id, 'record_set', best);
  await repository.commit(
    id,
    'record_set',
    recordPayload((await repository.workout(id))!, index: 1, reps: 6),
  );
  await repository.commit(id, 'complete_session', {});
  return id;
}

Json firstExercise(Json workout) =>
    (workout['exercises'] as List).first as Json;

void main() {
  for (final example in measuredExercises) {
    test('undo returns a ${example.name} to its original plan', () {
      final create = fixture();
      var child = 20;
      final exercise = example.prescription(
        () =>
            '10000000-0000-4000-8000-${(child++).toString().padLeft(12, '0')}',
      );
      Json apply(Json? previous, String command, Json payload, int revision) =>
          applyOperation(previous, {
            ...create,
            'command': command,
            'payload': payload,
          }, revision: revision)!;
      final planned = apply(null, 'create_empty_session', {
        ...create['payload'] as Json,
        'exercises': [],
      }, 1);
      final active = apply(planned, 'add_measured_exercise', {
        'exercise': exercise,
      }, 2);
      final target = {
        'session_exercise_id': exercise['session_exercise_id'],
        'set_id': (exercise['sets'] as List).first['set_id'],
      };
      final actual = {
        'load': exercise['loading_basis'] == 'bodyweight_only'
            ? null
            : {'value': '20', 'unit': 'kg', 'basis': exercise['loading_basis']},
        if (exercise['measurement_kind'] == 'duration')
          'duration': {'value': '45', 'unit': 's'}
        else
          'distance': {'value': '30', 'unit': 'm'},
      };
      final record = {
        ...target,
        'execution_status': 'completed',
        'completion_seq': 1,
        'actual': actual,
      };
      final recorded = apply(active, 'record_measurement', record, 3);
      final undone = apply(recorded, 'undo_recorded_set', target, 4);
      expect(allSets(undone).first, allSets(active).first);
      expect(allSets(recorded).first['observation']['actual'], actual);
      expect(
        () => apply(undone, 'undo_recorded_set', target, 5),
        throwsA(isA<WorkoutValidation>()),
      );
      final recordedAgain = apply(undone, 'record_measurement', record, 5);
      expect(allSets(recordedAgain).first['observation']['actual'], actual);
    });
  }

  test('completed workout keeps its status, order, and remaining progress after a durable undo', () async {
    final directory = await Directory.systemTemp.createTemp(
      'undo-recorded-set-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'undo-recorded-set-'),
    );
    final file = File('${directory.path}/workout.sqlite');
    var db = TrainingDatabase.open(file);
    var repository = WorkoutRepository(db, owner);
    addTearDown(() async {
      repository.dispose();
      await db.close();
    });
    await repository.initialize();
    final id = await completeTwoSets(repository);
    for (var revision = 1; revision <= 4; revision++) {
      await acknowledgeHead(repository, id, revision);
    }
    final original = (await repository.workout(id))!;
    final exercise = firstExercise(original);
    final first = allSets(original).first;
    final key = exerciseKey(exercise);
    MeasuredProgress progress(Json workout) =>
        buildMeasuredProgress(buildExerciseHistory([workout]).byExercise[key]!);
    expect(progress(original).repetitions, hasLength(2));
    expect(
      progress(original).records.highestLoads['kg']!.source.load!.original,
      '80',
    );
    expect(await repository.undoReviewedSet(id, exercise, first), isTrue);
    await expectLater(
      repository.undoReviewedSet(id, exercise, first),
      throwsA(isA<ReviewedSetChanged>()),
    );
    expect(await repository.prepareHead(id), isNull);
    final frozen = await repository.prepareHead(id, supersets: true);
    expect(frozen, contains('"command":"undo_recorded_set"'));
    repository.dispose();
    await db.close();

    db = TrainingDatabase.open(file);
    repository = WorkoutRepository(db, owner);
    await repository.initialize();
    expect(await repository.prepareHead(id, supersets: true), frozen);
    final updated = (await repository.workout(id))!;
    expect(updated['status'], 'completed');
    expect(updated['ended_at'], original['ended_at']);
    expect(allSets(updated).first['observation'], isNull);
    final remaining = allSets(updated).elementAt(1);
    expect(
      remaining['observation'],
      allSets(original).elementAt(1)['observation'],
    );
    expect(progress(updated).repetitions, hasLength(1));
    expect(
      progress(updated).records.highestLoads['kg']!.source.load!.original,
      '60',
    );
    final journal = await db
        .customSelect(
          'SELECT payload FROM local_observations ORDER BY local_seq',
        )
        .get();
    final revisions = [
      for (final entry in journal)
        jsonDecode(entry.read<String>('payload')) as Json,
    ];
    expect(revisions, hasLength(3));
    expect(revisions.first['actual'], first['observation']['actual']);
    expect(revisions.last['command'], 'undo_recorded_set');
    expect(revisions.last.containsKey('actual'), isFalse);
    await expectLater(
      repository.undoReviewedSet(id, firstExercise(updated), remaining),
      throwsA(isA<WorkoutValidation>()),
    );
  });

  testWidgets(
    'undo demands confirmation and updates the historical workout at narrow width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = TrainingDatabase(NativeDatabase.memory());
      final repository = WorkoutRepository(db, owner);
      addTearDown(() async {
        repository.dispose();
        await db.close();
      });
      await repository.initialize();
      final id = await completeTwoSets(repository);
      final scope = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(repository),
          supersetEditingProvider.overrideWithValue(true),
        ],
      );
      addTearDown(scope.dispose);
      await scope.read(workoutsProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: MaterialApp(home: WorkoutScreen(sessionId: id)),
        ),
      );
      await tester.pumpAndSettle();
      final undo = find.byTooltip('Undo recorded set 1');
      await revealCatalog(tester, undo);
      await tester.tap(undo);
      await tester.pumpAndSettle();
      expect(find.text('Undo recorded set?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(undo, findsOneWidget);
      await tester.tap(undo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo recorded set'));
      await tester.pumpAndSettle();
      expect(find.text('Set marked unperformed'), findsOneWidget);
      expect(undo, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
