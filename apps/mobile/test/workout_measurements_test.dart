import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_presentation.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/catalog_ui.dart';
import 'support/sync_server.dart';

void main() {
  test(
    'duration and distance conversions are exact and retain input units',
    () {
      final duration = <String, dynamic>{'value': '0.125', 'unit': 'min'};
      final distance = <String, dynamic>{'value': '0.00125', 'unit': 'km'};
      expect(canonicalMeasurement(duration, SetEntryField.duration), '7.5');
      expect(canonicalMeasurement(distance, SetEntryField.distance), '1.25');
      expect(duration, {'value': '0.125', 'unit': 'min'});
      expect(
        () => canonicalMeasurement({
          'value': '-1',
          'unit': 'min',
        }, SetEntryField.duration),
        throwsA(isA<WorkoutValidation>()),
      );
      expect(
        () => canonicalMeasurement({
          'value': '1.2',
          'unit': 's',
        }, SetEntryField.distance),
        throwsA(isA<WorkoutValidation>()),
      );
    },
  );

  test('measurements honor the primary exercise type and distinguish zero and skipped', () {
    final plank = measuredExercises.first.prescription(() => 'unused');
    final carry = measuredExercises.last.prescription(() => 'unused');
    Json observation(Json? actual, {String status = 'completed'}) => {
      'execution_status': status,
      'actual': actual,
    };
    expect(
      () => validateObservation(
        observation({
          'load': null,
          'distance': {'value': '12', 'unit': 'm'},
        }),
        plank,
      ),
      throwsA(isA<WorkoutValidation>()),
    );
    expect(
      () => validateObservation(
        observation({
          'load': null,
          'duration': {'value': '0', 'unit': 's'},
        }),
        plank,
      ),
      throwsA(isA<WorkoutValidation>()),
    );
    validateObservation(
      observation({
        'load': null,
        'duration': {'value': '0', 'unit': 's'},
      }, status: 'failed'),
      plank,
    );
    validateObservation(observation(null, status: 'skipped'), carry);
    expect(
      () => validateObservation(
        observation({
          'load': {'value': '10', 'unit': 'kg', 'basis': 'per_implement'},
          'duration': {'value': '30', 'unit': 's'},
        }),
        carry,
      ),
      throwsA(isA<WorkoutValidation>()),
    );
  });

  testWidgets(
    'carry editor records load, distance and optional time at 320 px',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final database = TrainingDatabase(NativeDatabase.memory());
      final repo = WorkoutRepository(database, testOwner);
      final scope = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        scope.dispose();
        repo.dispose();
        await database.close();
      });
      await repo.initialize();
      final id = await repo.startEmptyWorkout();
      final exercise = measuredExercises.last.prescription(repo.newId);
      await repo.editActiveWorkout(
        id,
        (await repo.workout(id))!['local_seq'] as int,
        'add_measured_exercise',
        {'exercise': exercise},
      );
      await scope.read(workoutsProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: MaterialApp(home: WorkoutScreen(sessionId: id)),
        ),
      );
      await tester.pumpAndSettle();

      Finder field(String label) => find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.labelText?.startsWith(label) ?? false),
      );
      Future<void> enter(String label, String text) async {
        final input = field(label);
        await revealCatalog(tester, input);
        await tester.enterText(input, text);
        await tester.pumpAndSettle();
      }

      await enter('Load (kg', '24.5');
      await enter('Actual distance (m)', '35');
      await enter('Duration (optional) (s)', '18.5');
      expect(field('Actual reps'), findsNothing);
      tester.testTextInput.hide();
      final record = find.widgetWithText(FilledButton, 'Record set');
      await revealCatalog(tester, record);
      await tester.tap(record);
      await tester.pumpAndSettle();
      final item = allSets((await repo.workout(id))!).first;
      expect(item['observation']['actual'], {
        'load': {'value': '24.5', 'unit': 'kg', 'basis': 'per_implement'},
        'duration': {'value': '18.5', 'unit': 's'},
        'distance': {'value': '35', 'unit': 'm'},
        'effort': null,
      });
      expect(setSummary(item), contains('24.5 kg · 18.5 s · 35 m'));
      expect(tester.takeException(), isNull);
    },
  );
}
