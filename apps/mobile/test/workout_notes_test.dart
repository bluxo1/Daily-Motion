import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/sync_provider.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/catalog_ui.dart';
import 'support/owned_fixture.dart';
import 'support/sync_server.dart';

void main() {
  test('validates plain text and its Unicode length without truncating it', () {
    final limit = '\u{1F9D7}' * workoutNoteLimit;
    expect(validateWorkoutNote(limit), limit);
    expect(
      () => validateWorkoutNote('${limit}x'),
      throwsA(isA<WorkoutValidation>()),
    );
    expect(
      () => validateWorkoutNote('bad\x00text'),
      throwsA(isA<WorkoutValidation>()),
    );
    expect(validateWorkoutNote('  First\r\nSecond  '), '  First\nSecond  ');
    expect(validateWorkoutNote(' \n '), isNull);
  });

  test('version 12 migration, restart and note revisions preserve frozen workout bytes', () async {
    final directory = await Directory.systemTemp.createTemp(
      'dm-workout-notes-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'dm-workout-notes-'),
    );
    final file = File('${directory.path}/owner.sqlite');
    var db = TrainingDatabase.open(file);
    var repository = WorkoutRepository(db, testOwner);
    addTearDown(() async {
      repository.dispose();
      await db.close();
    });

    Future<void> reopen() async {
      repository.dispose();
      await db.close();
      db = TrainingDatabase.open(file);
      repository = WorkoutRepository(db, testOwner);
      await repository.initialize();
    }

    await repository.initialize();
    final id = await repository.startFoundationWorkout();
    final frozen = await repository.prepareHead(id);
    final before = await repository.workout(id);
    await db.customStatement('DROP TABLE workout_note_sync');
    await db.customStatement('DROP TABLE workout_notes');
    await db.customStatement('PRAGMA user_version=12');
    await reopen();

    expect((await repository.readWorkoutNote(id)).revision, 0);
    await repository.saveWorkoutNote(id, 'Technique cue', 0);
    await reopen();

    final note = await repository.readWorkoutNote(id);
    expect(note.body, 'Technique cue');
    expect(note.revision, 1);
    expect(await repository.workout(id), before);
    expect(await repository.prepareHead(id), frozen);
    expect(frozen, isNot(contains('Technique cue')));
    expect(await repository.pendingCount(), 1);

    await repository.saveWorkoutNote(id, '', note.revision);
    expect((await repository.readWorkoutNote(id)).body, isNull);
    await expectLater(
      repository.saveWorkoutNote(id, 'Stale edit', 0),
      throwsA(isA<WorkoutNoteChanged>()),
    );
    expect((await repository.readWorkoutNote(id)).revision, 2);
  });

  test('owner guard and authoritative erasure protect local notes', () async {
    final directory = await Directory.systemTemp.createTemp(
      'dm-workout-notes-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'dm-workout-notes-'),
    );
    final db = TrainingDatabase.open(File('${directory.path}/owner.sqlite'));
    final repository = WorkoutRepository(db, testOwner);
    final other = WorkoutRepository(db, '20000000-0000-4000-8000-000000000002');
    addTearDown(() async {
      other.dispose();
      repository.dispose();
      await db.close();
    });

    await repository.initialize();
    final id = await repository.startEmptyWorkout();
    await repository.saveWorkoutNote(id, 'Private cue', 0);
    await expectLater(
      other.readWorkoutNote(id),
      throwsA(isA<WorkoutValidation>()),
    );
    await expectLater(
      other.saveWorkoutNote(id, 'Wrong account', 1),
      throwsA(isA<WorkoutValidation>()),
    );
    await repository.signOut();
    await expectLater(
      repository.readWorkoutNote(id),
      throwsA(isA<WorkoutValidation>()),
    );
    await repository.unlockVerifiedOwner(testOwner);
    expect((await repository.readWorkoutNote(id)).body, 'Private cue');

    await repository.discardUnsentEmptyWorkout(
      id,
      (await repository.workout(id))!['local_seq'] as int,
    );
    expect(
      await db.customSelect('SELECT body FROM workout_notes').get(),
      isEmpty,
    );
    final next = await repository.startEmptyWorkout();
    await repository.saveWorkoutNote(next, 'Another private cue', 0);
    await repository.disableRemoteAccount();
    expect(
      await db.customSelect('SELECT body FROM workout_notes').get(),
      isEmpty,
    );
  });

  test('approval queues one immutable note revision at a time', () async {
    final db = TrainingDatabase(NativeDatabase.memory());
    final repository = WorkoutRepository(db, testOwner);
    addTearDown(() async {
      repository.dispose();
      await db.close();
    });
    await repository.initialize();
    final id = await repository.startEmptyWorkout();
    const generation = '20000000-0000-4000-8000-000000000010';
    Json account(int revision, String? body) => {
      'generation': generation,
      'owner_id': testOwner,
      'session_id': id,
      'revision': revision,
      'body': body,
    };
    await repository.saveWorkoutNote(id, 'Existing private note', 0);
    await repository.installWorkoutNote(
      id,
      generation,
      account(1, 'Account text'),
    );
    final existing = await repository.readWorkoutNote(id);
    expect(existing.body, 'Existing private note');
    expect(existing.enabled, false);
    expect(await repository.pendingWorkoutNoteBody(id), isNull);

    await repository.saveWorkoutNote(
      id,
      existing.body!,
      existing.revision,
      sync: true,
    );
    final frozen = (await repository.pendingWorkoutNoteBody(id))!;
    final reviewed = await repository.readWorkoutNote(id);
    await repository.saveWorkoutNote(
      id,
      'Edit while sending',
      reviewed.revision,
    );
    expect(await repository.pendingWorkoutNoteBody(id), frozen);
    await repository.installWorkoutNote(
      id,
      generation,
      account(2, existing.body),
      frozen: frozen,
      result: 'accepted',
    );
    final successor = (await repository.pendingWorkoutNoteBody(id))!;
    expect(jsonDecode(successor)['body'], 'Edit while sending');
    expect(jsonDecode(successor)['expected_revision'], 2);
    expect(
      jsonDecode(successor)['mutation_id'],
      isNot(jsonDecode(frozen)['mutation_id']),
    );
    await repository.installWorkoutNote(
      id,
      generation,
      account(3, 'Peer edit'),
      frozen: successor,
      result: 'conflict',
    );
    final conflict = await repository.readWorkoutNote(id);
    expect(conflict.body, 'Edit while sending');
    expect(conflict.conflicted, true);
    await repository.useAccountWorkoutNote(id, conflict.revision);
    expect((await repository.readWorkoutNote(id)).body, 'Peer edit');
    expect(await repository.pendingWorkoutNoteBody(id), isNull);
  });

  testWidgets('explicit approval queues an existing private note offline', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final db = TrainingDatabase(NativeDatabase.memory());
    final repository = WorkoutRepository(db, testOwner);
    final transport = HttpSyncTransport(
      Uri.parse('http://127.0.0.1:1'),
      () async => null,
      allowLoopbackHttp: true,
    );
    final coordinator = SyncCoordinator(repository, transport)
      ..foreground(false);
    final scope = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        syncCoordinatorProvider.overrideWithValue(coordinator),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      scope.dispose();
      await coordinator.close();
      transport.close();
      repository.dispose();
      await db.close();
    });
    await repository.initialize();
    final id = await repository.startEmptyWorkout();
    await repository.saveWorkoutNote(id, 'Device note', 0);
    await scope.read(workoutsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(home: WorkoutScreen(sessionId: id)),
      ),
    );
    await tester.pumpAndSettle();

    final edit = find.text('Edit private note');
    await revealCatalog(tester, edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    final approval = find.widgetWithText(
      CheckboxListTile,
      'Sync this note to my account',
    );
    await revealCatalog(tester, approval);
    expect(tester.widget<CheckboxListTile>(approval).value, false);
    expect((await repository.readWorkoutNote(id)).enabled, false);
    await tester.tap(approval);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save and sync'));
    await tester.pumpAndSettle();

    final saved = await repository.readWorkoutNote(id);
    expect(saved.enabled, true);
    expect(saved.body, 'Device note');
    expect(saved.cloud, isNull);
    expect(find.text('Private note waiting to sync'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'private note editor preserves review, cancellation and historical access at 320 px',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final db = TrainingDatabase(NativeDatabase.memory());
      final repository = WorkoutRepository(db, testOwner);
      final scope = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        scope.dispose();
        repository.dispose();
        await db.close();
      });
      await repository.initialize();
      final id = await repository.startEmptyWorkout();
      await scope.read(workoutsProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: MaterialApp(home: WorkoutScreen(sessionId: id)),
        ),
      );

      Future<void> tap(String text) async {
        await tester.pumpAndSettle();
        final button = find.text(text);
        await revealCatalog(tester, button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await tester.pumpAndSettle();
      await tap('Add private note');
      await tester.enterText(find.byType(TextField), 'Discard this edit');
      await tap('Cancel');
      expect((await repository.readWorkoutNote(id)).body, isNull);

      await tap('Add private note');
      await tester.enterText(
        find.byType(TextField),
        'a' * (workoutNoteLimit + 1),
      );
      await tap('Save note');
      expect(
        find.text('Use at most $workoutNoteLimit characters.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'My offline edit');
      await repository.saveWorkoutNote(id, 'Saved in another window', 0);
      await tap('Save note');
      expect(
        find.textContaining('Saved note: Saved in another window'),
        findsOneWidget,
      );
      expect(find.text('My offline edit'), findsOneWidget);
      await tap('Save my edit');
      expect((await repository.readWorkoutNote(id)).body, 'My offline edit');

      await repository.commit(id, 'abandon_session', {});
      await scope.read(workoutsProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.text('My offline edit'), findsOneWidget);
      await tap('Edit private note');
      await tester.enterText(find.byType(TextField), '');
      await tap('Save note');
      expect((await repository.readWorkoutNote(id)).body, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
