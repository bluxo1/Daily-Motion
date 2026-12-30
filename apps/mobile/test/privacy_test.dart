import 'dart:io';

import 'package:daily_motion/auth/account_controller.dart';
import 'package:daily_motion/auth/local_owners.dart';
import 'package:daily_motion/auth/secure_storage.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/privacy_actions.dart';
import 'package:daily_motion/features/privacy_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show owner, recordPayload;
import 'supersets_test.dart' show groupedPlan;
import 'support/auth_fakes.dart';
import 'support/sync_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'device export includes pending training, observations, drafts and notes',
    () async {
      final db = TrainingDatabase(NativeDatabase.memory());
      final repo = WorkoutRepository(db, owner);
      addTearDown(() async {
        repo.dispose();
        await db.close();
      });
      await repo.initialize();
      final id = await repo.startFoundationWorkout();
      final workout = (await repo.workout(id))!;
      final set = allSets(workout).last;
      await repo.saveDraft(set['set_id'] as String, {'reps': '8'});
      await repo.commit(id, 'record_set', recordPayload(workout));
      await repo.saveWorkoutNote(id, 'Device-only cue', 0);
      final export = await collectPrivacyExport(
        repo,
        null,
        synchronized: false,
      );
      final text = canonicalJson(export);
      expect(text, contains('Device-only cue'));
      expect(text, contains(id));
      expect((export['device'] as Json)['drafts'], hasLength(1));
      expect((export['device'] as Json)['observations'], hasLength(1));
      expect(export.containsKey('synchronized'), isFalse);

      await eraseReviewedWorkout(repo, null, (await repo.workout(id))!);
      expect(await repo.workout(id), isNull);
      expect(await repo.pendingCount(), 0);
      expect(
        canonicalJson(await repo.exportDeviceTraining()),
        isNot(contains('Device-only cue')),
      );
    },
  );

  test('a frozen outbox prevents unconfirmed device-only erasure', () async {
    final db = TrainingDatabase(NativeDatabase.memory());
    final repo = WorkoutRepository(db, owner);
    addTearDown(() async {
      repo.dispose();
      await db.close();
    });
    await repo.initialize();
    final id = await repo.startFoundationWorkout();
    final frozen = await repo.prepareHead(id, supersets: true);
    expect(frozen, isNotNull);
    final workout = (await repo.workout(id))!;
    expect(
      await repo.eraseNeverSentWorkout(id, workout['local_seq'] as int),
      isFalse,
    );
    expect(await repo.prepareHead(id, supersets: true), frozen);
    expect(await repo.workout(id), isNotNull);
  });

  test(
    'erased routine workouts cannot be recreated by the same start attempt',
    () async {
      final db = TrainingDatabase(NativeDatabase.memory());
      final repo = WorkoutRepository(db, owner);
      addTearDown(() async {
        repo.dispose();
        await db.close();
      });
      await repo.initialize();
      final routine = await repo.saveRoutine(
        id: repo.newId(),
        expectedRevision: 0,
        plan: groupedPlan(),
      );
      final attempt = repo.newId();
      Future<String> start() => repo.startRoutine(
        routineId: routine.id,
        templateId: routine.templateId,
        attemptId: attempt,
        timezone: 'UTC',
      );
      final session = await start();
      await eraseReviewedWorkout(repo, null, (await repo.workout(session))!);
      await expectLater(start(), throwsA(isA<WorkoutValidation>()));
      expect(await repo.workouts(), isEmpty);
      expect(await repo.routine(routine.id), isNotNull);
    },
  );

  testWidgets(
    'privacy shows offline sign-in restrictions without claiming success',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final server = SyncServer();
      final account = AccountController(
        provider: FakeOtpProvider(testSession(owner, DateTime.now().toUtc())),
        gateway: FakeAccountGateway({owner: server}),
        storage: SecureSessionStorage(
          MemoryProtectedStorage(),
          'privacy-widget',
        ),
        stores: LocalOwnerStores(Directory('unused-privacy-test')),
        syncTransport: (_, _) => server,
      );
      await tester.pumpWidget(
        MaterialApp(home: PrivacyScreen(account: account)),
      );
      await tester.tap(find.text('Export this device'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in to export your training.').hitTestable(),
        findsOneWidget,
      );
      final sendCode = find.text('Send verification code');
      await tester.scrollUntilVisible(sendCode, 220);
      await tester.tap(sendCode);
      await tester.pumpAndSettle();
      expect(find.text('Sign in online to continue.'), findsOneWidget);
      expect(find.text('Training export saved.'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(account.close);
    },
  );

  test(
    'the export writer preserves cancellation and storage failure',
    () async {
      const channel = MethodChannel('daily_motion/privacy_export');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      messenger.setMockMethodCallHandler(channel, (_) async => false);
      expect(await savePrivacyExport({'source': 'device'}), isFalse);
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'export_write_failed');
      });
      await expectLater(
        savePrivacyExport({'source': 'device'}),
        throwsA(isA<PlatformException>()),
      );
    },
  );
}
