import 'package:daily_motion/auth/configuration.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/exercise_history.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/home_screen.dart';
import 'package:daily_motion/features/measured_progress_provider.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'entry_preferences_account_test.dart' show choose, openPreferences;
import 'measured_progress_account_test.dart' show navigateChart, recordRoutine;
import 'multi_exercise_test.dart' show multiPlan;
import 'support/auth_fakes.dart' show ownerB;
import 'train_activation_test.dart' show AccountHarness;

void main() {
  testWidgets(
    'combined records, preference defaults and explicit draft reuse survive real owner-file reopening and offline expiry',
    (tester) async {
      final h = AccountHarness(tester);
      debugPrint('combined: open account');
      await h.open();
      addTearDown(h.close);
      debugPrint('combined: verify owner');
      await h.signIn();
      debugPrint('combined: open preferences');
      await openPreferences(tester);
      await choose(tester, h, 'Default load unit', 'Pounds (lb)');
      await choose(tester, h, 'Training focus', 'Strength');
      await choose(tester, h, 'Default effort scale', 'RPE');
      debugPrint('combined: save preferences');
      await h.tap('Save on this device');
      expect(find.text('Saved on this device.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      ProviderContainer container() => ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen, skipOffstage: false)),
      );
      debugPrint('combined: create completed source');
      final plan = multiPlan(h.repo, name: 'Private combined journey');
      final (completed, exercise) = await recordRoutine(
        h,
        container(),
        plan,
        '33.250000',
      );
      debugPrint('combined: source persisted');
      final historical = canonicalJson(await h.repo.workout(completed));
      final identity = exerciseKey(exercise);
      debugPrint('combined: open charts');
      await navigateChart(tester, identity);
      debugPrint('combined: open records');
      await h.tap('View measured records');
      await h.reveal(find.text('33.250000 kg'));
      final source = find.text('Open source workout').first;
      await h.reveal(source);
      debugPrint('combined: open source');
      await tester.tap(source);
      await tester.pumpAndSettle();
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(
        tester.widget<WorkoutScreen>(find.byType(WorkoutScreen)).sessionId,
        completed,
      );
      debugPrint('combined: reopen files');
      await h.reopen();
      expect((await h.repo.entryPreferences()).unit, 'lb');
      final routine = (await h.repo.routines()).single;
      debugPrint('combined: start active workout');
      final active = await h.repo.startRoutine(
        routineId: routine.id,
        templateId: routine.templateId,
        attemptId: h.repo.newId(),
        timezone: 'UTC',
      );
      debugPrint('combined: refresh workout projection');
      await container().read(workoutsProvider.notifier).refresh();
      await tester.pumpAndSettle();
      debugPrint('combined: resume workout');
      await h.tap('Resume workout');
      Finder editor(String set) => find.byWidgetPredicate(
        (w) => w is SetEditor && w.item['set_id'] == set && !w.correction,
      );
      Finder fields(Finder e) =>
          find.descendant(of: e, matching: find.byType(TextField));
      Finder action(Finder e, String text) =>
          find.descendant(of: e, matching: find.text(text));
      final sets = allSets((await h.repo.workout(active))!).toList();
      final first = editor(sets[0]['set_id'] as String);
      await h.reveal(first);
      // Explicit prescribed kg wins over the owner's preferred lb. Only blank
      // entry defaults may use preferences; no measurement conversion occurs.
      expect(
        tester.widget<TextField>(fields(first).at(0)).decoration!.labelText,
        startsWith('Load (kg,'),
      );
      for (final (index, value) in ['44.500001', '8', '2'].indexed) {
        await h.reveal(fields(first).at(index));
        await tester.enterText(fields(first).at(index), value);
      }
      await h.reveal(action(first, 'Record set'));
      debugPrint('combined: record first set');
      await tester.tap(action(first, 'Record set'));
      await tester.pumpAndSettle();
      final secondId = sets[1]['set_id'] as String;
      final second = editor(secondId);
      final frozen = await h.repo.prepareHead(active);
      final pending = await h.repo.pendingCount();
      final beforeCopy = canonicalJson(await h.repo.workout(active));
      await h.reveal(action(second, 'Use previous working set'));
      await tester.tap(action(second, 'Use previous working set'));
      await tester.pumpAndSettle();
      debugPrint('combined: accept draft copy');
      await tester.tap(find.text('Copy to draft'));
      await tester.pumpAndSettle();
      expect(canonicalJson(await h.repo.workout(active)), beforeCopy);
      expect(await h.repo.prepareHead(active), frozen);
      expect(await h.repo.pendingCount(), pending);
      expect((await h.repo.draft(secondId))!['effort'], '');
      expect((await h.repo.draft(secondId))!['load'], '44.500001');
      expect((await h.repo.draft(secondId))!['unit'], 'kg');
      expect(
        allSets((await h.repo.workout(active))!)
            .where((s) => s['observation'] != null),
        hasLength(1),
      );
      h.provider.refreshFailure = const AuthFailure('network_unavailable');
      h.now = h.now.add(const Duration(hours: 2));
      debugPrint('combined: reopen files');
      await h.reopen();
      expect(h.account.local, isNotNull);
      expect((await h.repo.entryPreferences()).unit, 'lb');
      expect((await h.repo.draft(secondId))!['effort'], '');
      expect(await h.repo.prepareHead(active), frozen);
      debugPrint('combined: resume workout');
      await h.tap('Resume workout');
      await h.reveal(second);
      expect(
        tester.widget<TextField>(fields(second).at(0)).controller!.text,
        '44.500001',
      );
      expect(
        tester.widget<TextField>(fields(second).at(2)).controller!.text,
        '',
      );
      await h.reveal(action(second, 'Record set'));
      await tester.tap(action(second, 'Record set'));
      await tester.pumpAndSettle();
      final performed = allSets((await h.repo.workout(active))!).toList();
      expect(performed.where((s) => s['observation'] != null), hasLength(2));
      expect(performed[1]['observation']['actual']['effort'], isNull);
      expect(
        performed[1]['observation']['actual']['load']['value'],
        '44.500001',
      );
      expect(await h.repo.draft(secondId), isNull);
      // Observe the actual records route before awaiting its derived model.
      // A cold FutureProvider schedules work on Flutter's fake clock; directly
      // awaiting it without pumping would stall this harness, not the app.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await navigateChart(tester, identity);
      await h.tap('View measured records');
      await h.reveal(find.text('33.250000 kg'));
      debugPrint('combined: read derived records');
      final record = await container().read(
        measuredProgressProvider(identity).future,
      );
      expect(
        record.records.highestLoads['kg']!.source.load!.original,
        '33.250000',
      );
      expect(record.records.highestLoads['kg']!.source.workoutId, completed);
      debugPrint('combined: reopen files');
      await h.reopen();
      debugPrint('combined: open preferences');
      await openPreferences(tester);
      await choose(tester, h, 'Default load unit', 'Kilograms (kg)');
      debugPrint('combined: save preferences');
      await h.tap('Save on this device');
      expect(canonicalJson(await h.repo.workout(completed)), historical);
      expect(await h.repo.prepareHead(active), frozen);
      debugPrint('combined: sign out');
      await h.drain(h.account.signOut());
      await tester.pumpAndSettle();
      h.provider.refreshFailure = null;
      debugPrint('combined: verify other owner');
      await h.signIn(owner: ownerB);
      expect((await h.repo.entryPreferences()).revision, 0);
      expect(await h.repo.workouts(), isEmpty);
      expect(await h.repo.draft(secondId), isNull);
      expect(find.textContaining('Private combined journey'), findsNothing);
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
