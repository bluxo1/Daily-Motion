import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/rest_timer.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:daily_motion/design/theme.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show fixture, recordPayload;
import 'support/sync_server.dart' show testOwner;

class FailingTimerRepository extends WorkoutRepository {
  FailingTimerRepository(super.db, super.ownerId);

  @override
  Future<bool> cancelTimer(RestTimerRevision expected) async {
    throw const FileSystemException('synthetic private path');
  }
}

void main() {
  late TrainingDatabase database;
  late WorkoutRepository repository;
  late ProviderContainer container;
  late String id;

  Future<void> keyboardNext(WidgetTester tester, Finder field) async {
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    final editor = tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );
    expect(editor.focusNode.hasFocus, isTrue);
  }

  Future<void> open(
    WidgetTester tester, {
    bool failCancel = false,
    String unit = 'kg',
  }) async {
    database = TrainingDatabase(NativeDatabase.memory());
    repository = failCancel
        ? FailingTimerRepository(database, testOwner)
        : WorkoutRepository(database, testOwner);
    await repository.initialize();
    final creation = fixture();
    id = creation['aggregate_id'] as String;
    final prescription = creation['payload'] as Json;
    for (final exercise in prescription['exercises'] as List) {
      for (final item in exercise['sets'] as List) {
        item['planned']['load']['unit'] = unit;
      }
    }
    await repository.commit(id, 'create_session', prescription);
    final payload = recordPayload((await repository.workout(id))!);
    (payload['actual'] as Json)['effort'] = {
      'scale': 'rir',
      'value': '2',
      'source': 'self_reported',
    };
    payload['actual']['load']['unit'] = unit;
    await repository.commit(id, 'record_set', payload);
    container = ProviderContainer(
      overrides: [repositoryProvider.overrideWithValue(repository)],
    );
    await container.read(workoutsProvider.future);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      repository.dispose();
      await database.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: motionTheme(Brightness.light),
          home: WorkoutScreen(sessionId: id),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'timer cancellation failure retains timer and offers a safe retry',
    (tester) async {
      await open(tester, failCancel: true);
      await tester.scrollUntilVisible(
        find.text('Cancel'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Rest timer could not be cancelled. Retry.'),
        findsOneWidget,
      );
      expect(await repository.timerDeadline(id), isNotNull);
      expect(find.textContaining('synthetic private path'), findsNothing);
      expect(find.text('Cancel'), findsOneWidget);
    },
  );

  testWidgets(
    'pending set keyboard advances through the fields before recording',
    (tester) async {
      await open(tester);
      final count = await repository.pendingCount();
      final load = find.widgetWithText(TextField, 'Load (kg, total external)');
      final reps = find.widgetWithText(TextField, 'Actual reps');
      final effort = find.widgetWithText(TextField, 'Actual effort (optional)');
      await tester.ensureVisible(load);
      await tester.enterText(load, '61');
      await keyboardNext(tester, reps);
      await tester.enterText(reps, '7');
      await keyboardNext(tester, effort);
      await tester.enterText(effort, '3');
      expect(await repository.pendingCount(), count);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final observation = allSets((await repository.workout(id))!)
          .elementAt(1)['observation'];
      expect(observation['actual']['load']['value'], '61');
      expect(observation['actual']['reps'], 7);
      expect(observation['actual']['effort']['value'], '3');
      expect(await repository.pendingCount(), count + 1);
    },
  );

  testWidgets('correction keyboard advances to reason before submitting', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Correct set 1'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    final load = find.descendant(
      of: sheet,
      matching: find.widgetWithText(TextField, 'Load (kg, total external)'),
    );
    final reps = find.descendant(
      of: sheet,
      matching: find.widgetWithText(TextField, 'Actual reps'),
    );
    final effort = find.descendant(
      of: sheet,
      matching: find.widgetWithText(TextField, 'Actual effort (optional)'),
    );
    final reason = find.descendant(
      of: sheet,
      matching: find.widgetWithText(TextField, 'Correction reason'),
    );
    await tester.ensureVisible(load);
    await tester.enterText(load, '61');
    await keyboardNext(tester, reps);
    await tester.enterText(reps, '7');
    await keyboardNext(tester, effort);
    await tester.enterText(effort, '3');
    await keyboardNext(tester, reason);
    expect(find.text('Save correction'), findsOneWidget);
    await tester.enterText(reason, 'Corrected effort');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Save correction'), findsNothing);
    expect(
      allSets((await repository.workout(id))!)
          .first['observation']['actual']['effort']['value'],
      '3',
    );
  });

  testWidgets('recorded set exposes effort alongside load, reps and outcome', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await open(tester);
      expect(find.textContaining('RIR 2'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('completed.*60 kg.*5.*RIR 2')),
        findsOneWidget,
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('planned pounds are labelled with their prescribed unit', (
    tester,
  ) async {
    await open(tester, unit: 'lb');
    expect(find.textContaining('Planned 60 lb'), findsNWidgets(2));
    expect(find.textContaining('Planned 60 kg'), findsNothing);
  });

  testWidgets('rest adjustments fit a narrow large-text workout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics = tester.ensureSemantics();
    try {
      await open(tester);
      final add = find.text('Add 15s');
      await tester.scrollUntilVisible(
        add,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Add 15 seconds to rest timer'),
        findsOneWidget,
      );
      final before = (await repository.timerDeadline(id))!;
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(
        await repository.timerDeadline(id),
        before.add(const Duration(seconds: 15)),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'correction keyboard Done reveals validation in a short viewport',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      final correct = find.byTooltip('Correct set 1');
      await tester.scrollUntilVisible(
        correct,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(correct);
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      Finder field(String label) => find.descendant(
        of: sheet,
        matching: find.widgetWithText(TextField, label),
      );
      final reps = field('Actual reps');
      await tester.ensureVisible(reps);
      await tester.enterText(reps, '9');
      final reason = field('Correction reason');
      await tester.ensureVisible(reason);
      await tester.showKeyboard(reason);
      tester.view.viewInsets = const FakeViewPadding(bottom: 540);
      await tester.pumpAndSettle();
      await tester.ensureVisible(reason);
      final before = await repository.workout(id);
      final count = await repository.pendingCount();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final message = find.text('Give a correction reason.');
      expect(message, findsOneWidget);
      expect(message.hitTestable(at: const Alignment(0, -0.9)), findsOneWidget);
      expect(tester.getTopLeft(message).dy, inInclusiveRange(0, 180));
      expect(
        tester
            .getSemantics(message)
            .getSemanticsData()
            .flagsCollection
            .isLiveRegion,
        isTrue,
      );
      expect(tester.widget<TextField>(reps).controller!.text, '9');
      expect(await repository.workout(id), before);
      expect(await repository.pendingCount(), count);
      await tester.ensureVisible(reason);
      await tester.enterText(reason, 'Reviewed the count');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      final observation = allSets((await repository.workout(id))!)
          .first['observation'];
      expect(observation['actual']['reps'], 9);
      expect(observation['correction_reason'], 'Reviewed the count');
      expect(await repository.pendingCount(), count + 1);
    },
  );

  testWidgets('correction errors identify invalid load, reps and effort', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Correct set 1'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    Finder field(String label) => find.descendant(
      of: sheet,
      matching: find.widgetWithText(TextField, label),
    );
    final reason = field('Correction reason');
    await tester.ensureVisible(reason);
    await tester.enterText(reason, 'Reviewed the result');
    final before = await repository.workout(id);
    final count = await repository.pendingCount();
    final save = find.widgetWithText(FilledButton, 'Save correction');
    for (final (label, invalid, message, corrected) in [
      (
        'Load (kg, total external)',
        '-1',
        'Enter a non-negative decimal load.',
        '61,25',
      ),
      ('Actual reps', '1000', 'Enter whole reps from 0 to 999.', '9'),
      (
        'Actual effort (optional)',
        '3.5',
        'RIR uses whole values 0–10; RPE uses half steps 1–10.',
        '',
      ),
    ]) {
      final input = field(label);
      await tester.ensureVisible(input);
      await tester.enterText(input, invalid);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final feedback = find.text(message);
      expect(feedback.hitTestable(), findsOneWidget);
      expect(
        tester.getTopLeft(feedback).dy - tester.getBottomLeft(input).dy,
        8,
      );
      expect(tester.widget<TextField>(input).controller!.text, invalid);
      expect(
        tester.widget<TextField>(reason).controller!.text,
        'Reviewed the result',
      );
      expect(await repository.workout(id), before);
      expect(await repository.pendingCount(), count);
      await tester.ensureVisible(input);
      await tester.enterText(input, corrected);
      await tester.pumpAndSettle();
      expect(feedback, findsNothing);
    }

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    final observation = allSets((await repository.workout(id))!)
        .first['observation'];
    expect(observation['actual']['load']['value'], '61.25');
    expect(observation['actual']['reps'], 9);
    expect(observation['actual']['effort'], isNull);
    expect(await repository.pendingCount(), count + 1);
  });

  testWidgets(
    'correction save stays reachable while editing load above the keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      final correct = find.byTooltip('Correct set 1');
      await tester.scrollUntilVisible(
        correct,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(correct);
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      final reason = find.descendant(
        of: sheet,
        matching: find.widgetWithText(TextField, 'Correction reason'),
      );
      await tester.ensureVisible(reason);
      await tester.enterText(reason, 'Adjusted load');
      final load = find.descendant(
        of: sheet,
        matching: find.widgetWithText(TextField, 'Load (kg, total external)'),
      );
      await tester.ensureVisible(load);
      await tester.enterText(load, '61');
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, 'Save correction');
      expect(save.hitTestable(), findsOneWidget);
      expect(tester.getRect(save).bottom, lessThanOrEqualTo(400));

      tester.view.viewInsets = const FakeViewPadding(bottom: 540);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      expect(tester.getRect(save).bottom, lessThanOrEqualTo(180));
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      expect(
        tester.widget<TextField>(reason).controller!.text,
        'Adjusted load',
      );

      final count = await repository.pendingCount();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      final observation = allSets((await repository.workout(id))!)
          .first['observation'];
      expect(observation['actual']['load']['value'], '61');
      expect(await repository.pendingCount(), count + 1);
    },
  );

  testWidgets(
    'large-text correction sheet remains usable with keyboard and back',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      try {
        await open(tester);
        await tester.scrollUntilVisible(
          find.byTooltip('Correct set 1'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Correct set 1'));
        await tester.pumpAndSettle();
        final reason = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(TextField, 'Correction reason'),
        );
        await tester.ensureVisible(reason);
        await tester.pumpAndSettle();
        await tester.tap(reason);
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await tester.ensureVisible(reason);
        await tester.pumpAndSettle();
        await tester.enterText(reason, 'Unsaved correction');
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Discard correction edits?'), findsOneWidget);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(reason).controller!.text,
          'Unsaved correction',
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard edits'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
        expect((await repository.workout(id))!['status'], 'active');
        expect(await repository.pendingCount(), 2);
      } finally {
        semantics.dispose();
      }
    },
  );
}
