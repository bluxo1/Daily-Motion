import 'dart:io';

import 'package:daily_motion/build_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'train_activation_test.dart' show AccountHarness;

void main() {
  testWidgets(
    'a narrow showcase can browse exercises and return without starting training',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final harness = AccountHarness(tester);
      addTearDown(harness.close);
      await harness.open();
      await harness.signIn();

      await harness.tap('Exercise library');
      final search = find.byKey(const ValueKey('catalog-search'));
      await tester.enterText(search, 'plank');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await harness.reveal(find.text('Plank'));
      expect(find.text('Plank'), findsOneWidget);
      expect(find.text('Choose exercise'), findsNothing);

      await tester.tap(find.byTooltip('Open 3D exercise library'));
      await tester.pumpAndSettle();
      expect(find.text('3D exercise library'), findsOneWidget);
      if (!Platform.isAndroid && !Platform.isIOS) {
        expect(
          find.text('The 3D viewer is available on Android and iOS.'),
          findsOneWidget,
        );
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(search).controller!.text, 'plank');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(await harness.repo.workouts(), isEmpty);

      await tester.tap(find.widgetWithText(NavigationDestination, 'Progress'));
      await tester.pumpAndSettle();
      final title = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Progress'),
      );
      final paragraph = tester.renderObject<RenderParagraph>(title);
      expect(
        paragraph.size.width,
        greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
      );
      await tester.tap(find.byTooltip('Account options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy'));
      await tester.pumpAndSettle();
      expect(find.text('Export this device'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    skip: !showcaseBuild,
  );
}
