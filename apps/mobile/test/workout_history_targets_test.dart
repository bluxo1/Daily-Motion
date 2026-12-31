import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/domain/routine.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/sync_provider.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_history.dart';
import 'package:daily_motion/features/workout_presentation.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show owner;
import 'support/catalog_ui.dart';

void main() {
  test('legacy sets distinguish an absent target from recorded zero', () {
    expect(
      historicalSetSummary({
        'planned': {'rest_seconds': 120},
        'observation': {
          'execution_status': 'failed',
          'actual': {
            'reps': 0,
            'load': {'value': '0.0', 'unit': 'lb'},
          },
        },
      }),
      'Planned: No target\nRecorded: failed · 0.0 lb · 0 reps',
    );
  });

  testWidgets('history exposes original targets and outcomes at large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final db = TrainingDatabase(NativeDatabase.memory());
    final repo = WorkoutRepository(db, owner);
    final scope = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(repo),
        supersetEditingProvider.overrideWithValue(true),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      scope.dispose();
      repo.dispose();
      await db.close();
    });
    await repo.initialize();
    final hold = measuredExercises.first.prescription(
      repo.newId,
      plannedSets: 1,
    );
    final carry = measuredExercises.last.prescription(
      repo.newId,
      plannedSets: 3,
    );
    hold['sets'][0]['planned'] = {
      'rest_seconds': 90,
      'duration': {'value': '0.750', 'unit': 'min'},
    };
    for (final set in carry['sets'] as List) {
      set['planned'] = {
        'rest_seconds': 90,
        'distance': {'value': '0.040', 'unit': 'km'},
      };
    }
    final routine = await repo.saveRoutine(
      id: repo.newId(),
      expectedRevision: 0,
      plan: RoutinePlan(name: 'Measured practice', exercises: [hold, carry]),
    );
    final id = await repo.startRoutine(
      routineId: routine.id,
      templateId: routine.templateId,
      attemptId: repo.newId(),
      timezone: 'UTC',
    );
    final root = (await repo.workout(id))!;
    final [sessionHold, sessionCarry] = (root['exercises'] as List)
        .cast<Json>();
    await repo.editActiveWorkout(id, root['local_seq'] as int, 'add_set', {
      'exercise_id': sessionCarry['session_exercise_id'],
      'set': {
        'set_id': repo.newId(),
        'set_class': 'working',
        'set_purpose': 'regular',
        'planned': {'rest_seconds': 0},
      },
    });
    Future<void> record(
      Json exercise,
      int slot,
      int seq,
      String status,
      Json? actual,
    ) => repo.commit(id, 'record_measurement', {
      'session_exercise_id': exercise['session_exercise_id'],
      'set_id': exercise['sets'][slot]['set_id'],
      'execution_status': status,
      'actual': actual,
      'completion_seq': seq,
      'order_source': 'logged',
    });
    await record(sessionHold, 0, 1, 'completed', {
      'load': null,
      'duration': {'value': '46.00', 'unit': 's'},
    });
    await record(sessionCarry, 0, 2, 'partial', {
      'load': {'value': '12.0', 'unit': 'lb', 'basis': 'per_implement'},
      'distance': {'value': '25.5', 'unit': 'm'},
      'duration': {'value': '19.0', 'unit': 's'},
    });
    await record(sessionCarry, 1, 3, 'skipped', null);
    await repo.commit(id, 'complete_session', {});
    final workouts = await scope.read(workoutsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: WorkoutHistory(
                workouts: workouts,
                onOpen: (id) => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => WorkoutScreen(sessionId: id),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Measured practice'));
    await tester.pumpAndSettle();

    final semantics = tester.ensureSemantics();
    try {
      for (final summary in [
        'Planned: duration 0.750 min\nRecorded: completed · duration 46.00 s',
        'Planned: distance 0.040 km\nRecorded: partial · 12.0 lb · duration 19.0 s · distance 25.5 m',
        'Planned: distance 0.040 km\nRecorded: skipped · No performance recorded',
        'Planned: distance 0.040 km\nRecorded: unperformed · No performance recorded',
        'Planned: No target\nRecorded: unperformed · No performance recorded',
      ]) {
        final target = find.text(summary);
        await revealCatalog(tester, target);
        expect(target, findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(summary))),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    } finally {
      semantics.dispose();
    }
  });
}
