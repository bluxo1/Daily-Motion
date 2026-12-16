import 'dart:async';

import 'package:daily_motion/auth/account_controller.dart';
import 'package:daily_motion/auth/configuration.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'train_activation_test.dart' show AccountHarness;
import 'support/auth_fakes.dart' show ownerB;
import 'support/sync_server.dart' show testOwner;

Future<void> openPreferences(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Entry preferences'));
  await tester.pumpAndSettle();
}

Future<void> choose(
  WidgetTester tester,
  AccountHarness h,
  String label,
  String value,
) async {
  final target = find.widgetWithText(DropdownButtonFormField<String>, label);
  await h.reveal(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
  await tester.tap(find.text(value).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'explicit preferences save once, reopen offline after expiry, and stay locked to each account',
    (tester) async {
      final h = AccountHarness(tester);
      await h.open();
      addTearDown(h.close);
      await h.signIn();
      await openPreferences(tester);
      await choose(tester, h, 'Default load unit', 'Pounds (lb)');
      await choose(tester, h, 'Training focus', 'Hypertrophy');
      await choose(tester, h, 'Default effort scale', 'RPE');
      await h.reveal(find.text('Save on this device'));
      await tester.tap(find.text('Save on this device'));
      await tester.tap(find.text('Save on this device'));
      await tester.pumpAndSettle();
      expect(find.text('Saved on this device.'), findsOneWidget);
      expect((await h.repo.entryPreferences()).revision, 1);
      h.provider.refreshFailure = const AuthFailure('network_unavailable');
      h.now = h.now.add(const Duration(hours: 2));
      await h.reopen();
      expect(h.account.local, isNotNull);
      await openPreferences(tester);
      expect(find.text('Pounds (lb)'), findsOneWidget);
      expect(find.text('Hypertrophy'), findsOneWidget);
      await h.drain(h.account.signOut());
      await tester.pumpAndSettle();
      expect(find.text('Hypertrophy'), findsNothing);
      h.provider.refreshFailure = null;
      await h.signIn(owner: ownerB);
      await openPreferences(tester);
      expect((await h.repo.entryPreferences()).revision, 0);
      expect(find.text('Hypertrophy'), findsNothing);
      await h.drain(h.account.signOut());
      await tester.pumpAndSettle();
      await h.signIn();
      await openPreferences(tester);
      expect(find.text('Hypertrophy'), findsOneWidget);
    },
  );

  testWidgets(
    'failed save retains selections, sanitizes SQL details and retries; local CAS preserves a concurrent editor',
    (tester) async {
      final h = AccountHarness(tester);
      await h.open();
      addTearDown(h.close);
      await h.signIn();
      await openPreferences(tester);
      await choose(tester, h, 'Default load unit', 'Pounds (lb)');
      await h.repo.db.customStatement(
        "CREATE TRIGGER preference_failure BEFORE INSERT ON entry_preferences BEGIN SELECT RAISE(ABORT,'PRIVATE PROFILE SQL'); END",
      );
      await h.tap('Save on this device');
      expect(
        find.textContaining('Save could not be confirmed'),
        findsOneWidget,
      );
      expect(find.textContaining('PRIVATE PROFILE SQL'), findsNothing);
      expect(find.text('Pounds (lb)'), findsOneWidget);
      await h.repo.db.customStatement('DROP TRIGGER preference_failure');
      // Another editor accepts a choice before this stale screen retries.
      await h.repo.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'kg',
        effortScale: 'rir',
        focus: 'strength',
      );
      await h.tap('Save on this device');
      expect(find.textContaining('Saved preferences changed'), findsOneWidget);
      expect((await h.repo.entryPreferences()).unit, 'kg');
      await h.tap('Reload saved preferences');
      expect(find.text('Discard unsaved selections?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Pounds (lb)'), findsOneWidget);
      await h.tap('Reload saved preferences');
      await tester.tap(find.text('Discard selections'));
      await tester.pumpAndSettle();
      expect(find.text('Kilograms (kg)'), findsOneWidget);
      await choose(tester, h, 'Default load unit', 'Pounds (lb)');
      await h.tap('Save on this device');
      expect((await h.repo.entryPreferences()).revision, 2);
      expect(find.text('Saved on this device.'), findsOneWidget);
    },
  );

  testWidgets(
    'current preference route observes authoritative disable and erases its private row',
    (tester) async {
      final h = AccountHarness(tester);
      await h.open();
      addTearDown(h.close);
      await h.signIn();
      await h.repo.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'lb',
        effortScale: 'rpe',
        focus: 'hypertrophy',
      );
      await openPreferences(tester);
      expect(find.text('Hypertrophy'), findsOneWidget);
      final done = Completer<void>();
      void changed() {
        if (h.account.state.phase == AccountPhase.disabled &&
            !done.isCompleted) {
          done.complete();
        }
      }

      h.account.addListener(changed);
      final coordinator = h.account.coordinator!;
      h.servers[testOwner]!.disabled = true;
      h.account.foreground(true);
      await h.drain(coordinator.synchronize(force: true));
      await tester.pumpAndSettle();
      await h.drain(done.future);
      expect(find.text('Hypertrophy'), findsNothing);
      expect(h.account.local, isNull);
      h.account.removeListener(changed);
    },
  );

  testWidgets(
    'back requires explicit discard of unsaved selections and never saves them',
    (tester) async {
      final h = AccountHarness(tester);
      await h.open();
      addTearDown(h.close);
      await h.signIn();
      await openPreferences(tester);
      await choose(tester, h, 'Training focus', 'Strength');
      final previousFocus = Focus.of(
        tester.element(find.text('Save on this device')),
      );
      previousFocus.requestFocus();
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved selections?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Save on this device'), findsOneWidget);
      expect(previousFocus.hasFocus, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard selections'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Entry preferences'), findsOneWidget);
      expect((await h.repo.entryPreferences()).revision, 0);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'preferences support320px 200percent keyboard save and back in ${brightness.name}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final h = AccountHarness(tester);
        await h.open();
        addTearDown(h.close);
        await h.signIn();
        final semantics = tester.ensureSemantics();
        try {
          await openPreferences(tester);
          await choose(tester, h, 'Training focus', 'Strength');
          await h.reveal(find.text('Save on this device'));
          Focus.of(tester.element(find.text('Save on this device')))
              .requestFocus();
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(
            find.bySemanticsLabel('Saved on this device.'),
            findsOneWidget,
          );
          expect((await h.repo.entryPreferences()).focus, 'strength');
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byTooltip('Entry preferences'), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
