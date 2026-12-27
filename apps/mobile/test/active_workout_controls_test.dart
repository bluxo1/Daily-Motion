import 'dart:convert';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/home_screen.dart';
import 'package:daily_motion/features/sync_provider.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/catalog_ui.dart';
import 'support/sync_server.dart';

void main() {
  late TrainingDatabase db;
  late WorkoutRepository repository;
  setUp(() async {
    db = TrainingDatabase(NativeDatabase.memory());
    repository = WorkoutRepository(db, testOwner);
    await repository.initialize();
  });
  tearDown(() async {
    repository.dispose();
    await db.close();
  });

  test(
    'discard never deletes an empty workout once the creation is frozen',
    () async {
      final first = await repository.startEmptyWorkout();
      final empty = (await repository.workout(first))!;
      expect(empty['exercises'], isEmpty);
      await expectLater(
        repository.startEmptyWorkout(),
        throwsA(isA<WorkoutValidation>()),
      );
      expect(await repository.prepareHead(first, structural: false), isNull);
      await repository.discardUnsentEmptyWorkout(
        first,
        empty['local_seq'] as int,
      );
      expect(await repository.workouts(), isEmpty);
      expect(await repository.pendingCount(), 0);

      final second = await repository.startEmptyWorkout();
      final state = (await repository.workout(second))!;
      final bytes = (await repository.prepareHead(second))!;
      expect(jsonDecode(bytes)['command'], 'create_empty_session');
      await expectLater(
        repository.discardUnsentEmptyWorkout(second, state['local_seq'] as int),
        throwsA(isA<WorkoutValidation>()),
      );
      expect(await repository.prepareHead(second, structural: false), isNull);
      expect(await repository.prepareHead(second), bytes);
      expect(await repository.workout(second), state);
      await repository.commit(second, 'abandon_session', {});
      expect((await repository.workout(second))!['status'], 'abandoned');
    },
  );

  test('offline edits compare the reviewed local sequence and preserve observations and drafts', () async {
    final id = await repository.startEmptyWorkout();
    final empty = (await repository.workout(id))!;
    final selected = curatedExercises.first.prescription(repository.newId);
    await repository.editActiveWorkout(
      id,
      empty['local_seq'] as int,
      'add_exercise',
      {'exercise': selected},
    );
    await expectLater(
      repository.editActiveWorkout(
        id,
        empty['local_seq'] as int,
        'skip_exercise',
        {'exercise_id': selected['session_exercise_id']},
      ),
      throwsA(isA<WorkoutValidation>()),
    );
    await repository.commit(
      id,
      'record_set',
      recordPayload((await repository.workout(id))!),
    );
    final reviewed = (await repository.workout(id))!;
    final observed = allSets(reviewed).first['observation'];
    final draft = selected['sets'][1]['set_id'] as String;
    await repository.saveDraft(draft, {'reps': '8'});
    final replacement = curatedExercises[1].prescription(repository.newId);
    await repository.editActiveWorkout(
      id,
      reviewed['local_seq'] as int,
      'substitute_exercise',
      {
        'exercise_id': selected['session_exercise_id'],
        'exercise': replacement,
        'reason': 'Bench unavailable',
      },
    );
    final after = (await repository.workout(id))!;
    expect(allSets(after).first['observation'], observed);
    expect(await repository.draft(draft), {'reps': '8'});
    expect(after['exercises'][0]['skipped'], true);
    expect(
      after['exercises'][1]['replaces_exercise_id'],
      selected['session_exercise_id'],
    );
    expect(after['exercises'][1]['substitution_reason'], 'Bench unavailable');
    expect(
      allSets(after).skip(3).every((set) => set['observation'] == null),
      true,
    );
  });

  testWidgets(
    'narrow Train starts empty and edits catalog exercises without recording sets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final scope = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(repository),
          structuralWorkoutEditingProvider.overrideWithValue(true),
        ],
      );
      addTearDown(scope.dispose);
      await scope.read(workoutsProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const MaterialApp(home: HomeScreen(syntheticFixture: false)),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await revealCatalog(tester, finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> choose(Finder button, CatalogDefinition definition) async {
        await tap(button);
        await tester.enterText(
          find.byKey(const ValueKey('catalog-search')),
          definition.name,
        );
        await tester.pumpAndSettle();
        final card = find.byKey(ValueKey('catalog-${definition.variantId}'));
        await revealCatalog(tester, card);
        await tap(
          find.descendant(of: card, matching: find.text('Choose exercise')),
        );
      }

      final start = find.text('Start empty workout');
      await tap(start);
      expect((await repository.workouts()).single['exercises'], isEmpty);
      final blank = find.text('No exercises yet');
      await revealCatalog(tester, blank);
      expect(blank, findsOneWidget);
      final finish = find.widgetWithText(OutlinedButton, 'Finish workout');
      await revealCatalog(tester, finish);
      expect(tester.widget<OutlinedButton>(finish).onPressed, isNull);
      await tap(find.byTooltip('Workout options'));
      await tap(find.text('Discard unsynced workout'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await repository.workouts()).single['exercises'], isEmpty);

      final add = find.text('Add exercise');
      final bench = curatedExercises.first;
      await choose(add, bench);
      await choose(add, bench);

      await tap(find.byTooltip('Edit ${bench.name}, exercise 1'));
      await tap(find.text('Add set'));
      final dialog = find.byType(AlertDialog);
      expect(find.text('Set class'), findsOneWidget);
      final setClass = find.descendant(
        of: dialog,
        matching: find.text('Working'),
      );
      await Scrollable.ensureVisible(tester.element(setClass), alignment: 0.3);
      await tester.pumpAndSettle();
      await tester.tap(setClass.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Warm-up').last);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Add set')),
      );
      await tester.pumpAndSettle();
      final expanded = (await repository.workouts()).single;
      final extra = expanded['exercises'][0]['sets'].last as Json;
      expect(extra['set_class'], 'warmup');
      expect(extra['set_purpose'], 'regular');
      expect(extra['observation'], isNull);

      final first = (await repository.workouts()).single;
      final ids = [
        for (final entry in first['exercises'] as List)
          entry['session_exercise_id'],
      ];
      expect(ids.toSet(), hasLength(2));
      expect(
        allSets(first).every(
          (set) => set['observation'] == null && set['planned']['reps'] == null,
        ),
        true,
      );

      await tap(find.byTooltip('Edit ${bench.name}, exercise 2'));
      await tap(find.text('Move earlier'));
      expect(
        (await repository.workouts())
            .single['exercises'][0]['session_exercise_id'],
        ids.last,
      );

      await tap(find.byTooltip('Edit ${bench.name}, exercise 1'));
      await tap(find.text('Skip exercise'));
      await tester.tap(find.text('Skip remaining sets'));
      await tester.pumpAndSettle();
      expect(
        (await repository.workouts()).single['exercises'][0]['skipped'],
        true,
      );

      await tap(find.byTooltip('Edit ${bench.name}, exercise 2'));
      await choose(find.text('Substitute exercise'), curatedExercises[1]);
      expect(find.text('Substitute exercise?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Substitute'));
      await tester.pumpAndSettle();
      expect(find.text('Give a reason for the substitution.'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Equipment unavailable',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Substitute'));
      await tester.pumpAndSettle();
      final edited = (await repository.workouts()).single;
      expect(edited['exercises'][2]['replaces_exercise_id'], ids.first);
      expect(allSets(edited).every((set) => set['observation'] == null), true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
