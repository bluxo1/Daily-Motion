import 'dart:async';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'draft_copy_test.dart' show recorded;
import 'repository_test.dart' show owner;

class HeldFinishRepository extends WorkoutRepository {
  HeldFinishRepository(super.db, super.ownerId);
  final release = Completer<void>();
  var finishes = 0;
  var failNextFinish = false;

  @override
  Future<bool> commit(String id, String command, Json payload) async {
    if (command == 'complete_session' || command == 'abandon_session') {
      finishes++;
      await release.future;
      if (failNextFinish) {
        failNextFinish = false;
        throw StateError('private storage error');
      }
    }
    return super.commit(id, command, payload);
  }
}

void main() {
  for (final (leaveWorkout, failWrite) in [
    (false, false),
    (false, true),
    (true, false),
  ]) {
    testWidgets('late finish leaves the next screen open '
        '(left workout: $leaveWorkout, save failed: $failWrite)', (
      tester,
    ) async {
      final db = TrainingDatabase(NativeDatabase.memory());
      final repo = HeldFinishRepository(db, owner);
      await repo.initialize();
      final id = await recorded(repo);
      repo.failNextFinish = failWrite;
      final navigator = GlobalKey<NavigatorState>();
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [repositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              navigatorKey: navigator,
              home: const Scaffold(body: Text('Workout list')),
            ),
          ),
        );
        final nav = navigator.currentState!;
        unawaited(
          nav.push<void>(
            MaterialPageRoute(builder: (_) => WorkoutScreen(sessionId: id)),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Workout options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Abandon workout'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Abandon'));
        await tester.pumpAndSettle();
        expect(repo.finishes, 1);
        expect((await repo.workout(id))!['status'], 'active');

        if (leaveWorkout) {
          nav.pop();
          await tester.pumpAndSettle();
        }
        unawaited(
          nav.push<void>(
            MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('Workout history')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        repo.release.complete();
        await tester.pumpAndSettle();

        expect(find.text('Workout history'), findsOneWidget);
        expect(
          find.textContaining('Workout could not be saved.'),
          findsNothing,
        );
        expect(
          (await repo.workout(id))!['status'],
          failWrite ? 'active' : 'abandoned',
        );
        nav.pop();
        await tester.pumpAndSettle();
        if (leaveWorkout) {
          expect(find.text('Workout list'), findsOneWidget);
        } else {
          expect(find.byType(WorkoutScreen), findsOneWidget);
          expect(
            find.byTooltip('Workout options'),
            failWrite ? findsOneWidget : findsNothing,
          );
        }
        expect(tester.takeException(), isNull);
      } finally {
        if (!repo.release.isCompleted) repo.release.complete();
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        await db.close();
      }
    });
  }

  for (final (abandon, confirm, failWrite) in [
    (false, false, false),
    (false, true, false),
    (true, false, false),
    (true, true, false),
    (false, true, true),
    (true, true, true),
  ]) {
    final action = abandon ? 'Abandon' : 'Finish';
    final choice = confirm ? action : 'Continue training';
    testWidgets('repeated $choice for $action, write failure=$failWrite', (
      tester,
    ) async {
      final db = TrainingDatabase(NativeDatabase.memory());
      final repo = HeldFinishRepository(db, owner);
      await repo.initialize();
      final id = await recorded(repo);
      repo.failNextFinish = failWrite;
      final before = (await repo.workout(id))!;
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [repositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => Scaffold(
                          body: TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => WorkoutScreen(sessionId: id),
                              ),
                            ),
                            child: const Text('Open workout'),
                          ),
                        ),
                      ),
                    ),
                    child: const Text('Landing'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Landing'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open workout'));
        await tester.pumpAndSettle();
        if (abandon) {
          await tester.tap(find.byTooltip('Workout options'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Abandon workout'));
        } else {
          await tester.scrollUntilVisible(
            find.text('Finish workout'),
            400,
            scrollable: find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.tap(find.text('Finish workout'));
        }
        await tester.pumpAndSettle();
        final decide = tester
            .widget<TextButton>(find.widgetWithText(TextButton, choice))
            .onPressed!;
        final otherChoice = tester
            .widget<TextButton>(
              find.widgetWithText(
                TextButton,
                confirm ? 'Continue training' : action,
              ),
            )
            .onPressed!;
        decide();
        decide();
        otherChoice();
        await tester.pumpAndSettle();
        // Even an accepted finish keeps this route until SQLite commits.
        expect(find.byType(WorkoutScreen), findsOneWidget);
        expect(repo.finishes, confirm ? 1 : 0);
        expect(await repo.workout(id), before);
        repo.release.complete();
        await tester.pumpAndSettle();
        if (failWrite) {
          expect(find.byType(WorkoutScreen), findsOneWidget);
          expect(await repo.workout(id), before);
          expect(
            find.textContaining('Workout could not be saved.'),
            findsOneWidget,
          );
          expect(find.textContaining('private storage error'), findsNothing);
          await tester.pump(const Duration(seconds: 4));
          await tester.pumpAndSettle();
          // A failed write permits a fresh confirmation and exactly one retry.
          if (abandon) {
            await tester.tap(find.byTooltip('Workout options'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Abandon workout'));
          } else {
            await tester.tap(find.text('Finish workout'));
          }
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(TextButton, action));
          await tester.pumpAndSettle();
          expect(repo.finishes, 2);
        }
        if (confirm) {
          expect(find.text('Open workout'), findsOneWidget);
          expect(find.text('Landing'), findsNothing);
          final after = (await repo.workout(id))!;
          expect(after['status'], abandon ? 'abandoned' : 'completed');
          expect(after['exercises'], before['exercises']);
        } else {
          expect(find.byType(WorkoutScreen), findsOneWidget);
          expect(await repo.workout(id), before);
        }
        expect(tester.takeException(), isNull);
      } finally {
        if (!repo.release.isCompleted) repo.release.complete();
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        await db.close();
      }
    });
  }
}
