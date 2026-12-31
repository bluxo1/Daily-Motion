import 'package:daily_motion/domain/exercise_history.dart';
import 'package:daily_motion/domain/measured_progress.dart';
import 'package:daily_motion/features/measured_progress_view.dart';
import 'package:daily_motion/features/workout_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'exercise_history_test.dart' show workout;
import 'hold_carry_progress_test.dart' show measuredExercise;
import 'measured_progress_widget_test.dart'
    show mountProjection, reveal, waitForMeasuredChart;

void main() {
  testWidgets(
    'carry comparisons and records have accessible original values and source actions',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 840);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final metres = measuredExercise(
        kind: 'distance',
        unit: 'm',
        load: '20',
        value: '40.500',
        elapsed: '18.50',
      );
      final kilometres = measuredExercise(
        kind: 'distance',
        unit: 'km',
        load: '20',
        value: '0.042000',
      );
      final opened = <String>[];
      final scope = await mountProjection(
        tester,
        [
          workout('gym', [metres]),
          workout('track', [kilometres]),
        ],
        metres,
        brightness: Brightness.dark,
        onOpen: opened.add,
      );
      await tester.tap(find.text('Measured charts'));
      await waitForMeasuredChart(tester, scope, exerciseKey(metres));
      final chart = find.byType(MeasuredScatter);
      await reveal(tester, chart);
      expect(
        find.bySemanticsLabel(RegExp('Carry distance .* scatter plot')),
        findsOneWidget,
      );
      final row = find.bySemanticsLabel(
        RegExp(r'40\.500 m.*Open source workout\.', dotAll: true),
      );
      await reveal(tester, row);
      expect(
        tester
            .getSemantics(row)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      expect(find.textContaining('Elapsed time 18.50 s'), findsOneWidget);
      final value = find.text('40.500 m');
      await reveal(tester, value);
      await tester.tap(value);
      expect(opened, ['gym']);

      final comparison = find.byType(
        DropdownButtonFormField<MeasurementSeries>,
      );
      await reveal(tester, comparison);
      await tester.tap(comparison);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('km · 20 kg').last);
      await tester.pumpAndSettle();
      await reveal(tester, chart);
      expect(tester.widget<MeasuredScatter>(chart).window.total, 1);
      await reveal(tester, find.text('0.042000 km'));

      final records = find.text('View measured records');
      await reveal(tester, records);
      await tester.tap(records);
      await tester.pumpAndSettle();
      final record = find.textContaining('0.042000 km · 20 kg');
      await reveal(tester, record);
      final card = find.ancestor(of: record, matching: find.byType(Card));
      final source = find.descendant(
        of: card,
        matching: find.text('Open source workout'),
      );
      await reveal(tester, source);
      await tester.tap(source);
      expect(opened, ['gym', 'track']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'hold charts and records explain when there are no eligible sets',
    (tester) async {
      final hold = measuredExercise(status: 'partial');
      await mountProjection(tester, [
        workout('partial', [hold]),
      ], hold);
      await tester.tap(find.text('Measured charts'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text(noEligibleMeasurements));
      expect(find.byType(MeasuredScatter), findsNothing);
      final records = find.text('View measured records');
      await reveal(tester, records);
      await tester.tap(records);
      await tester.pumpAndSettle();
      await reveal(tester, find.text(noEligibleMeasurements));
      expect(find.text('Open source workout'), findsNothing);
    },
  );
}
