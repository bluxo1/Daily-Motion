import 'package:daily_motion/build_features.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/routine_screen.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show owner;
import 'support/catalog_ui.dart';

void main() {
  test('release builds exclude the measured routine workflow', () {
    const flags = BuildFeatures(
      release: true,
      showcase: true,
      measuredRoutinesRequested: true,
    );
    expect(flags.measuredRoutines, isFalse);
    expect(flags.routines, isFalse);
  });

  testWidgets(
    'a measured routine preserves the planned original unit and starts unperformed',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 820);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final db = TrainingDatabase(NativeDatabase.memory());
      final repo = WorkoutRepository(db, owner);
      final scope = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          measuredRoutineEditingProvider.overrideWithValue(true),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        scope.dispose();
        repo.dispose();
        await db.close();
      });
      await repo.initialize();
      await scope.read(workoutsProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const MaterialApp(home: RoutineScreen()),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tap(Finder target) async {
        await revealCatalog(tester, target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      Future<void> enter(Finder target, String value) async {
        await revealCatalog(tester, target);
        await tester.enterText(target, value);
        await tester.pumpAndSettle();
      }

      await tap(find.text('New routine'));
      await enter(field('Routine name'), 'Hold practice');
      await tap(find.text('Add exercise'));
      await enter(find.byKey(const ValueKey('catalog-search')), 'Plank');
      final plank = find.ancestor(
        of: find.text('Plank'),
        matching: find.byType(Card),
      );
      await tap(
        find.descendant(of: plank, matching: find.text('Choose exercise')),
      );
      await tap(find.text('Remove planned set 3'));
      await tap(find.text('Remove planned set 2'));
      expect(field('Planned reps'), findsNothing);

      await enter(field('Planned duration'), '0');
      await tap(find.text('Save routine'));
      expect(find.text('Measured targets must be positive.'), findsOneWidget);
      await enter(field('Planned duration'), '0.750');
      await tap(
        find.ancestor(
          of: find.text('Duration unit'),
          matching: find.byType(DropdownButtonFormField<String>),
        ),
      );
      await tester.tap(find.text('Minutes (min)').last);
      await tester.pumpAndSettle();
      await tap(find.text('Save routine'));

      final saved = (await repo.routines()).single;
      expect(saved.plan.exercises.single['sets'][0]['planned']['duration'], {
        'value': '0.750',
        'unit': 'min',
      });
      await tap(find.byKey(const ValueKey('routine-timezone')));
      await tester.tap(find.text('UTC').last);
      await tester.pumpAndSettle();
      await tap(find.text('Start workout'));
      final workout = (await repo.workouts()).single;
      final item = allSets(workout).single;
      expect(item['planned']['duration'], {'value': '0.750', 'unit': 'min'});
      expect(item['observation'], isNull);
      final planned = find.text('Planned 0.750 min · unperformed');
      await revealCatalog(tester, planned);
      expect(planned, findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
