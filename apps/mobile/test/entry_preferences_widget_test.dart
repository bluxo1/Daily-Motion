import 'package:flutter_test/flutter_test.dart';

import 'train_activation_test.dart' show AccountHarness;

void main() {
  testWidgets(
    'verified owner can reach explicit device-local entry preferences',
    (tester) async {
      final h = AccountHarness(tester);
      await h.open();
      addTearDown(h.close);
      await h.signIn();
      expect(find.byTooltip('Entry preferences'), findsOneWidget);
      await tester.tap(find.byTooltip('Entry preferences'));
      await tester.pumpAndSettle();
      expect(find.text('Save on this device'), findsOneWidget);
      expect(find.textContaining('Not synchronized'), findsOneWidget);
    },
  );
}
