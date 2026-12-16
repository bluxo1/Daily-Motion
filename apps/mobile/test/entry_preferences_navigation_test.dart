import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'train_activation_test.dart' show AccountHarness;
import 'entry_preferences_account_test.dart' show openPreferences, choose;

void main() {
  for (final choice in ['Keep editing', 'Discard selections']) {
    testWidgets('repeated $choice resolves only the preference dialog', (
      tester,
    ) async {
      final h = AccountHarness(tester);
      await h.open();
      addTearDown(h.close);
      await h.signIn();
      await openPreferences(tester);
      await choose(tester, h, 'Default load unit', 'Pounds (lb)');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      final decide = tester
          .widget<TextButton>(find.widgetWithText(TextButton, choice))
          .onPressed!;
      decide();
      decide();
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved selections?'), findsNothing);
      if (choice == 'Keep editing') {
        expect(find.text('Pounds (lb)'), findsOneWidget);
      } else {
        expect(find.byTooltip('Entry preferences'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
