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

class HeldEditRepository extends WorkoutRepository {
  HeldEditRepository(super.db, super.ownerId);

  final entered = Completer<void>();
  final release = Completer<void>();
  bool holdDraft = false;

  @override
  Future<void> saveDraft(String setId, Json values) async {
    if (holdDraft) {
      entered.complete();
      await release.future;
    }
    await super.saveDraft(setId, values);
  }

  @override
  Future<bool> correctReviewedSet(
    String id,
    Json payload,
    Json reviewedObservation,
  ) async {
    entered.complete();
    await release.future;
    return super.correctReviewedSet(id, payload, reviewedObservation);
  }
}

Future<({HeldEditRepository repo, NavigatorState nav, String id})> mountWorkout(
  WidgetTester tester,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1200);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final db = TrainingDatabase(NativeDatabase.memory());
  final repo = HeldEditRepository(db, owner);
  addTearDown(() async {
    if (!repo.release.isCompleted) repo.release.complete();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    repo.dispose();
    await db.close();
  });
  await repo.initialize();
  final id = await recorded(repo);
  final key = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        navigatorKey: key,
        home: WorkoutScreen(sessionId: id),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (repo: repo, nav: key.currentState!, id: id);
}

void openAnotherScreen(NavigatorState nav) => unawaited(
  nav.push<void>(
    MaterialPageRoute(
      builder: (_) => const Scaffold(body: Text('Another screen')),
    ),
  ),
);

void main() {
  for (final (setting, features) in [
    ('default motion', const FakeAccessibilityFeatures()),
    (
      'Android remove animations',
      const FakeAccessibilityFeatures(disableAnimations: true),
    ),
    ('iOS reduce motion', const FakeAccessibilityFeatures(reduceMotion: true)),
  ]) {
    testWidgets('workout modals respect $setting', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final (:repo, :nav, :id) = await mountWorkout(tester);
      final before = await repo.workout(id);
      final count = await repo.pendingCount();
      final reduceMotion = features.disableAnimations || features.reduceMotion;

      Future<void> checkTransition(Finder content) async {
        await tester.pumpAndSettle();
        final route = ModalRoute.of(tester.element(content))!;
        for (final duration in [
          route.transitionDuration,
          route.reverseTransitionDuration,
        ]) {
          expect(duration.inMicroseconds, reduceMotion ? 0 : greaterThan(0));
        }
      }

      await tester.tap(find.byTooltip('Correct set 1'));
      await checkTransition(find.byType(BottomSheet));
      final reason = find.widgetWithText(TextField, 'Correction reason');
      await tester.ensureVisible(reason);
      await tester.enterText(reason, 'Checked the source');
      await nav.maybePop();
      await checkTransition(find.text('Discard correction edits?'));
      await tester.tap(find.text('Discard edits'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);

      final copy = find.text('Use previous working set');
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await checkTransition(find.text('Copy values into this draft?'));
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();

      final finish = find.text('Finish workout');
      await tester.ensureVisible(finish);
      await tester.tap(finish);
      await checkTransition(find.text('Finish workout?'));
      await tester.tap(find.text('Continue training'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Workout options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abandon workout'));
      await checkTransition(find.text('Abandon workout?'));
      await tester.tap(find.text('Continue training'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(await repo.workout(id), before);
      expect(await repo.pendingCount(), count);
    });
  }

  testWidgets('back and close ask before discarding an edited correction', (
    tester,
  ) async {
    final (:repo, :nav, :id) = await mountWorkout(tester);
    final before = await repo.workout(id);
    final count = await repo.pendingCount();
    await tester.tap(find.byTooltip('Correct set 1'));
    await tester.pumpAndSettle();
    final reason = find.widgetWithText(TextField, 'Correction reason');
    await tester.ensureVisible(reason);
    await tester.enterText(reason, 'Checked the notebook');

    // Back can arrive before a frame has rebuilt the sheet for this edit.
    await nav.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Discard correction edits?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(reason).controller!.text,
      'Checked the notebook',
    );
    await tester.tap(find.byTooltip('Close correction'));
    await tester.pumpAndSettle();
    final discard = tester
        .widget<TextButton>(find.widgetWithText(TextButton, 'Discard edits'))
        .onPressed!;
    discard();
    discard();
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byTooltip('Correct set 1'), findsOneWidget);
    expect(await repo.workout(id), before);
    expect(await repo.pendingCount(), count);
  });

  testWidgets(
    'a dirty correction survives a drag and a reverted edit closes directly',
    (tester) async {
      final (:repo, nav: _, :id) = await mountWorkout(tester);
      final before = await repo.workout(id);
      await tester.tap(find.byTooltip('Correct set 1'));
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      final reps = find.descendant(
        of: sheet,
        matching: find.widgetWithText(TextField, 'Actual reps'),
      );
      await tester.ensureVisible(reps);
      final original = tester.widget<TextField>(reps).controller!.text;
      await tester.enterText(reps, '8');
      await tester.pump();
      await tester.drag(
        find.text('Correct recorded set'),
        const Offset(0, 500),
      );
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);

      await tester.tapAt(const Offset(10, 20));
      await tester.pumpAndSettle();
      expect(find.text('Discard correction edits?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(reps).controller!.text, '8');

      await tester.enterText(reps, original);
      await tester.pump();
      await tester.tap(find.byTooltip('Close correction'));
      await tester.pumpAndSettle();
      expect(find.text('Discard correction edits?'), findsNothing);
      expect(sheet, findsNothing);
      expect(await repo.workout(id), before);
    },
  );

  testWidgets('a late copy preview stays off the next screen', (tester) async {
    final (:repo, :nav, :id) = await mountWorkout(tester);
    final before = (await repo.workout(id))!;
    final setId = allSets(before).elementAt(1)['set_id'] as String;
    final copy = find.text('Use previous working set');
    final confirm = find.text('Copy to draft');
    repo.holdDraft = true;
    await tester.enterText(find.byType(TextField).first, '88');
    await tester.pump();
    expect(repo.entered.isCompleted, isTrue);
    await tester.tap(copy);
    await tester.pump();
    openAnotherScreen(nav);
    await tester.pumpAndSettle();
    repo.release.complete();
    await tester.pumpAndSettle();

    expect(find.text('Another screen'), findsOneWidget);
    expect(confirm, findsNothing);
    expect((await repo.draft(setId))!['load'], '88');
    nav.pop();
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect((await repo.draft(setId))!['load'], '60.000001');
    expect(await repo.workout(id), before);
  });

  testWidgets('a covered copy dialog cannot consume a late callback', (
    tester,
  ) async {
    final (:repo, :nav, :id) = await mountWorkout(tester);
    final setId =
        allSets((await repo.workout(id))!).elementAt(1)['set_id'] as String;
    await tester.tap(find.text('Use previous working set'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(TextButton, 'Copy to draft');
    final late = tester.widget<TextButton>(confirm).onPressed!;
    openAnotherScreen(nav);
    await tester.pumpAndSettle();
    late();
    await tester.pumpAndSettle();

    expect(find.text('Another screen'), findsOneWidget);
    expect(await repo.draft(setId), isNull);
    nav.pop();
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect((await repo.draft(setId))!['load'], '60.000001');
  });

  testWidgets('a late correction closes only its own sheet', (tester) async {
    final (:repo, :nav, :id) = await mountWorkout(tester);
    final count = await repo.pendingCount();
    await tester.tap(find.byTooltip('Correct set 1'));
    await tester.pumpAndSettle();
    final reason = find.widgetWithText(TextField, 'Correction reason');
    await tester.ensureVisible(reason);
    await tester.enterText(reason, 'Checked the original log');
    final save = find.text('Save correction');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repo.entered.isCompleted, isTrue);
    await nav.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Discard correction edits?'), findsNothing);
    openAnotherScreen(nav);
    await tester.pumpAndSettle();
    repo.release.complete();
    await tester.pumpAndSettle();

    expect(find.text('Another screen'), findsOneWidget);
    expect(await repo.pendingCount(), count + 1);
    final observation = allSets((await repo.workout(id))!).first['observation'];
    expect(observation['correction_reason'], 'Checked the original log');
    nav.pop();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byTooltip('Correct set 1'), findsOneWidget);
  });
}
