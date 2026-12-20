import 'dart:async';
import 'dart:convert';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'draft_recovery_widget_test.dart' show closeEditor, mountEditor;
import 'repository_test.dart' show owner;
import 'workout_editor_navigation_test.dart' show mountWorkout;

Finder loadField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      (widget.decoration?.labelText?.startsWith('Load (') ?? false),
);

void main() {
  test(
    'load steps preserve precision and reject invalid or out-of-range values',
    () {
      expect(steppedLoad('60.000001', 'kg', 1), '62.500001');
      expect(steppedLoad('62.500001', 'kg', -1), '60.000001');
      expect(steppedLoad('40,000001', 'lb', 1), '45.000001');
      expect(steppedLoad('5', 'lb', -1), '0');
      expect(steppedLoad('', 'kg', 1), '2.5');
      expect(steppedLoad('', 'kg', -1), isNull);
      expect(steppedLoad('2', 'kg', -1), isNull);
      expect(steppedLoad('9999999.999999', 'lb', 1), isNull);
      expect(steppedLoad('1.0000001', 'kg', 1), isNull);
      expect(steppedLoad('-1', 'kg', 1), isNull);
      expect(steppedLoad('10', 'unknown', 1), isNull);
    },
  );

  testWidgets('pound load steps preserve exact editable values at large text', (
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
      final load = loadField();
      await tester.ensureVisible(load);
      await tester.enterText(load, '40,000001');
      await tester.pumpAndSettle();
      final add = find.widgetWithText(TextButton, '+5 lb');
      final subtract = find.widgetWithText(TextButton, '−5 lb');
      expect(add, findsOneWidget);
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      final increase = tester.widget<TextButton>(add).onPressed!;
      increase();
      increase();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(load).controller!.text, '50.000001');
      await tester.tap(subtract);
      await tester.pumpAndSettle();

      expect(await repo.draft(setId), {...stored, 'load': '45.000001'});
      expect(await repo.workout(id), before);
      expect(await repo.timerDeadline(id), timer);
      expect(await repo.prepareHead(id), frozen);
      expect(await repo.pendingCount(), count);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('a stale load button cannot use the unit installed by a copy', (
    tester,
  ) async {
    final repo = WorkoutRepository(
      TrainingDatabase(NativeDatabase.memory()),
      owner,
    );
    closeEditor(tester, repo, Completer<void>());
    final (:setId, id: _) = await mountEditor(tester, repo);
    final stale = tester
        .widget<TextButton>(find.widgetWithText(TextButton, '+5 lb'))
        .onPressed!;
    await tester.tap(find.text('Use previous working set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy to draft'));
    await tester.pumpAndSettle();
    stale();
    await tester.pumpAndSettle();
    final restored = (await repo.draft(setId))!;
    expect(restored['unit'], 'kg');
    expect(restored['load'], '60.000001');
    expect(find.text('+2.5 kg'), findsOneWidget);
  });

  testWidgets('kilogram load steps in a correction require deliberate save', (
    tester,
  ) async {
    final (:repo, nav: _, :id) = await mountWorkout(tester);
    final before = await repo.workout(id);
    final count = await repo.pendingCount();
    await tester.tap(find.byTooltip('Correct set 1'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    final add = find.descendant(
      of: sheet,
      matching: find.widgetWithText(TextButton, '+2.5 kg'),
    );
    expect(add, findsOneWidget);
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    final load = find.descendant(of: sheet, matching: loadField());
    expect(tester.widget<TextField>(load).controller!.text, '62.500001');
    final close = find.byTooltip('Close correction');
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard edits'));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(await repo.workout(id), before);
    expect(await repo.pendingCount(), count);
  });

  testWidgets('saving a stepped correction retains the original observation', (
    tester,
  ) async {
    final (:repo, nav: _, :id) = await mountWorkout(tester);
    final before = (await repo.workout(id))!;
    final count = await repo.pendingCount();
    await tester.tap(find.byTooltip('Correct set 1'));
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    final add = find.descendant(
      of: sheet,
      matching: find.widgetWithText(TextButton, '+2.5 kg'),
    );
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(await repo.workout(id), before);
    expect(await repo.pendingCount(), count);

    final reason = find.widgetWithText(TextField, 'Correction reason');
    await tester.ensureVisible(reason);
    await tester.enterText(reason, 'Checked my training notes');
    final save = find.widgetWithText(FilledButton, 'Save correction');
    await tester.ensureVisible(save);
    repo.release.complete();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(sheet, findsNothing);
    expect(await repo.pendingCount(), count + 1);
    final corrected = allSets((await repo.workout(id))!).first['observation'];
    expect(corrected['actual']['load'], {
      'value': '62.500001',
      'unit': 'kg',
      'basis': 'total_external',
    });
    expect(corrected['correction_reason'], 'Checked my training notes');

    final revisions = await repo.db
        .customSelect(
          'SELECT payload FROM local_observations ORDER BY local_seq',
        )
        .get();
    expect(revisions, hasLength(2));
    final original =
        jsonDecode(revisions.first.read<String>('payload')) as Json;
    expect(original['actual']['load'], {
      'value': '60.000001',
      'unit': 'kg',
      'basis': 'total_external',
    });
  });
}
