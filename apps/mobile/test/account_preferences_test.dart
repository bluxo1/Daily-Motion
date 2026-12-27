import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/entry_preferences.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/account_preferences_screen.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/sync/contract_validation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'support/owned_fixture.dart';
import 'support/sync_server.dart';

Json preferences({
  String setup = 'required',
  String? unit,
  String? focus,
  String? effort,
  int revision = 0,
  String generation = testGeneration,
  String owner = testOwner,
}) => {
  'owner_id': owner,
  'generation': generation,
  'revision': revision,
  'setup': setup,
  'unit': unit,
  'focus': focus,
  'effort_scale': effort,
};

void main() {
  late Directory directory;
  late File file;
  late TrainingDatabase db;
  late WorkoutRepository repo;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('account-preferences-');
    file = File('${directory.path}/owner.sqlite');
    db = TrainingDatabase.open(file);
    repo = WorkoutRepository(db, testOwner);
    await repo.initialize();
  });

  tearDown(() async {
    repo.dispose();
    await db.close();
    await deleteOwnedTemporaryDirectory(directory, 'account-preferences-');
  });

  Future<void> reopen() async {
    repo.dispose();
    await db.close();
    db = TrainingDatabase.open(file);
    repo = WorkoutRepository(db, testOwner);
    await repo.initialize();
  }

  test('required offline setup survives reopen with immutable bytes and preserves training', () async {
    final id = await repo.startFoundationWorkout();
    final frozen = (await repo.prepareHead(id))!;
    await repo.requirePreferenceDiscovery();
    expect((await repo.accountPreferences()).setupRequired, true);
    await repo.installAccountPreferences(preferences());
    expect((await repo.accountPreferences()).setupRequired, true);
    await expectLater(
      repo.queueAccountPreferences(reviewed: preferences(), skip: true),
      throwsA(isA<EntryPreferenceConflict>()),
    );
    await repo.queueAccountPreferences(
      reviewed: preferences(),
      skip: false,
      unit: 'lb',
      focus: 'strength',
      effortScale: 'rpe',
    );
    final body = (await repo.accountPreferences()).pending!;
    expect((await repo.accountPreferences()).setupRequired, false);
    await reopen();
    expect((await repo.accountPreferences()).uploadBody, body);
    expect((await repo.effectiveEntryPreferences()).unit, 'lb');
    expect((await repo.effectiveEntryPreferences()).effortScale, 'rpe');
    await repo.installAccountPreferenceResult(body, {
      'status': 'duplicate',
      'preferences': preferences(
        setup: 'complete',
        unit: 'lb',
        focus: 'strength',
        effort: 'rpe',
        revision: 1,
      ),
    });
    expect((await repo.accountPreferences()).pending, isNull);
    expect(await repo.prepareHead(id), frozen);
  });

  test('legacy choices stay local until explicitly promoted and conflict keeps both choices', () async {
    await repo.saveLocalEntryPreferences(
      expectedRevision: 0,
      unit: 'lb',
      focus: 'strength',
      effortScale: 'rpe',
    );
    final optional = preferences(setup: 'optional');
    await repo.installAccountPreferences(optional);
    await repo.queueAccountPreferences(reviewed: optional, skip: true);
    await repo.installAccountPreferenceResult(
      (await repo.accountPreferences()).pending!,
      {
        'status': 'accepted',
        'preferences': preferences(setup: 'skipped', revision: 1),
      },
    );
    final skipped = (await repo.accountPreferences()).cloud!;
    expect(skipped['unit'], isNull);
    expect((await repo.effectiveEntryPreferences()).unit, 'lb');
    await repo.queueAccountPreferences(
      reviewed: skipped,
      skip: false,
      unit: 'lb',
      focus: 'strength',
      effortScale: 'rpe',
    );
    final body = (await repo.accountPreferences()).pending!;
    final account = preferences(
      setup: 'complete',
      revision: 2,
      unit: 'kg',
      focus: 'hypertrophy',
      effort: 'rir',
      generation: const Uuid().v4(),
    );
    await repo.installAccountPreferenceResult(body, {
      'status': 'conflict',
      'preferences': account,
    });
    await reopen();
    final state = await repo.accountPreferences();
    expect(state.cloud, account);
    expect(state.uploadBody, isNull);
    expect(state.pending, body);
    expect(jsonDecode(body)['unit'], 'lb');
    await expectLater(
      repo.queueAccountPreferences(
        reviewed: skipped,
        skip: false,
        unit: 'lb',
        focus: 'strength',
      ),
      throwsA(isA<EntryPreferenceConflict>()),
    );
    await repo.queueAccountPreferences(
      reviewed: account,
      skip: false,
      unit: 'lb',
      focus: 'strength',
      effortScale: 'rpe',
    );
    final replacement = (await repo.accountPreferences()).uploadBody!;
    final command = jsonDecode(replacement) as Json;
    expect(command['mutation_id'], isNot(jsonDecode(body)['mutation_id']));
    expect(command['expected_revision'], account['revision']);
    expect(command['expected_generation'], account['generation']);
    final latest = {...account, 'revision': 3};
    await repo.installAccountPreferenceResult(replacement, {
      'status': 'conflict',
      'preferences': latest,
    });
    await repo.useConfirmedAccountPreferences(replacement, latest);
    expect((await repo.effectiveEntryPreferences()).unit, 'kg');
    expect((await repo.entryPreferences()).unit, 'lb');
    await expectLater(
      repo.installAccountPreferences({
        ...account,
        'owner_id': const Uuid().v4(),
      }),
      throwsA(isA<ContractViolation>()),
    );
    await repo.signOut();
    await expectLater(
      repo.accountPreferences(),
      throwsA(isA<WorkoutValidation>()),
    );
    await repo.unlockVerifiedOwner(testOwner);
    expect((await repo.effectiveEntryPreferences()).unit, 'kg');
  });

  test('schema 9 installs an empty preference cache and preserves unsigned workout bytes', () async {
    final id = await repo.startFoundationWorkout();
    final body = (await repo.prepareHead(id))!;
    await db.customStatement('DROP TABLE account_training_preferences');
    await db.customStatement('PRAGMA user_version=9');
    await reopen();
    expect((await repo.accountPreferences()).cloud, isNull);
    expect(await repo.prepareHead(id), body);
  });

  testWidgets(
    'required setup is accessible and needs explicit unit and focus',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final scope = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(repo)],
      );
      await tester.runAsync(() async {
        await repo.installAccountPreferences(preferences());
        await scope.read(accountPreferencesProvider.future);
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const MaterialApp(
            home: AccountPreferenceGate(training: Text('Training home')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Skip setup'), findsNothing);
      expect(find.text('Training home'), findsNothing);
      final save = find.widgetWithText(
        FilledButton,
        'Save account preferences',
      );
      await tester.scrollUntilVisible(save, 140);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      scope.dispose();
    },
  );
}
