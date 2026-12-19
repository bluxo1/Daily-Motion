import 'dart:async';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'draft_recovery_widget_test.dart' show closeEditor, mountEditor;
import 'repository_test.dart' show owner;
import 'workout_editor_navigation_test.dart' show mountWorkout;

Finder repButton(String label) => find.byWidgetPredicate(
  (widget) => widget is IconButton && widget.tooltip == label,
);

void main() {
  final more = repButton('Increase reps by one');
  final less = repButton('Decrease reps by one');
  final reps = find.widgetWithText(TextField, 'Actual reps');

  testWidgets('quick reps are accessible and persist only an editable draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = WorkoutRepository(
      TrainingDatabase(NativeDatabase.memory()),
      owner,
    );
    closeEditor(tester, repo, Completer<void>());
    final (:id, :setId) = await mountEditor(tester, repo);
    final before = await repo.workout(id);
    final stored = (await repo.draft(setId))!;
    final timer = await repo.timerDeadline(id);
    final frozen = await repo.prepareHead(id);
    final count = await repo.pendingCount();
    final semantics = tester.ensureSemantics();
    try {
      expect(more, findsOneWidget);
      await tester.ensureVisible(more);
      await tester.pumpAndSettle();
      expect(tester.getSize(more).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(less).height, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      final increase = tester.widget<IconButton>(more).onPressed!;
      increase();
      increase();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(reps).controller!.text, '10');
      await tester.tap(less);
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(reps).controller!.text, '9');
      expect(tester.testTextInput.isVisible, isFalse);
      expect(await repo.draft(setId), {...stored, 'reps': '9'});
      expect(await repo.workout(id), before);
      expect(await repo.timerDeadline(id), timer);
      expect(await repo.prepareHead(id), frozen);
      expect(await repo.pendingCount(), count);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('quick reps respect empty, invalid, and boundary values', (
    tester,
  ) async {
    final repo = WorkoutRepository(
      TrainingDatabase(NativeDatabase.memory()),
      owner,
    );
    closeEditor(tester, repo, Completer<void>());
    final (:setId, id: _) = await mountEditor(tester, repo);
    for (final (text, canIncrease, canDecrease) in [
      ('', true, false),
      ('0', true, false),
      ('999', false, true),
      ('1000', false, false),
      ('-1', false, false),
      ('2.5', false, false),
    ]) {
      await tester.ensureVisible(reps);
      await tester.enterText(reps, text);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(more).onPressed != null, canIncrease);
      expect(tester.widget<IconButton>(less).onPressed != null, canDecrease);
      expect((await repo.draft(setId))!['reps'], text);
    }
    await tester.enterText(reps, '');
    await tester.pumpAndSettle();
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(less);
    await tester.pumpAndSettle();
    expect((await repo.draft(setId))!['reps'], '0');
  });

  testWidgets('quick reps in a correction still require deliberate save', (
    tester,
  ) async {
    final (:repo, nav: _, :id) = await mountWorkout(tester);
    final before = await repo.workout(id);
    final count = await repo.pendingCount();
    await tester.tap(find.byTooltip('Correct set 1'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    final add = find.descendant(of: sheet, matching: more);
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    final edit = find.descendant(of: sheet, matching: reps);
    expect(tester.widget<TextField>(edit).controller!.text, '6');
    await tester.tap(find.byTooltip('Close correction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard edits'));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(await repo.workout(id), before);
    expect(await repo.pendingCount(), count);
  });
}
