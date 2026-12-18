import 'dart:async';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:drift/drift.dart' show ApplyInterceptor;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'draft_copy_test.dart' show entry, recorded;
import 'draft_copy_widget_test.dart' show HeldDraftWrite;
import 'repository_test.dart' show owner;

class FailedDraftRead extends WorkoutRepository {
  FailedDraftRead(super.db, super.ownerId);

  int reads = 0;
  final release = Completer<void>();

  @override
  Future<Json?> draft(String setId) async {
    if (++reads == 1) throw StateError('private read detail');
    await release.future;
    return super.draft(setId);
  }
}

Future<({String id, String setId})> mountEditor(
  WidgetTester tester,
  WorkoutRepository repo,
) async {
  await repo.initialize();
  final id = await recorded(repo);
  final exercise = (await repo.workout(id))!['exercises'][0] as Json;
  final item = exercise['sets'][1] as Json;
  final setId = item['set_id'] as String;
  await repo.saveDraft(setId, entry);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SetEditor(
              sessionId: id,
              exercise: exercise,
              item: item,
              onSaved: () => fail('A draft retry must stay unperformed'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (id: id, setId: setId);
}

void closeEditor(
  WidgetTester tester,
  WorkoutRepository repo,
  Completer<void> release,
) {
  addTearDown(() async {
    if (!release.isCompleted) release.complete();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    repo.dispose();
    await repo.db.close();
  });
}

void main() {
  testWidgets('a failed restore retries once and restores the stored draft', (
    tester,
  ) async {
    final repo = FailedDraftRead(
      TrainingDatabase(NativeDatabase.memory()),
      owner,
    );
    closeEditor(tester, repo, repo.release);
    final (:id, :setId) = await mountEditor(tester, repo);
    final before = await repo.workout(id);
    final count = await repo.pendingCount();
    final retry = find.widgetWithText(TextButton, 'Retry draft restore');
    expect(find.textContaining('Draft could not be restored'), findsOneWidget);
    expect(find.textContaining('private read detail'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(TextField), findsNothing);

    final activate = tester.widget<TextButton>(retry).onPressed!;
    activate();
    activate();
    await tester.pump();
    expect(repo.reads, 2);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    repo.release.complete();
    await tester.pumpAndSettle();

    expect(retry, findsNothing);
    expect(find.textContaining('Load (lb'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '40',
    );
    expect(await repo.draft(setId), entry);
    expect(await repo.workout(id), before);
    expect(await repo.pendingCount(), count);
  });

  testWidgets('a failed autosave retries the current entry without recording', (
    tester,
  ) async {
    final writer = HeldDraftWrite();
    final db = TrainingDatabase(NativeDatabase.memory().interceptWith(writer));
    final repo = WorkoutRepository(db, owner);
    final release = Completer<void>();
    closeEditor(tester, repo, release);
    final (:id, :setId) = await mountEditor(tester, repo);
    final before = await repo.workout(id);
    final count = await repo.pendingCount();
    await db.customStatement(
      "CREATE TRIGGER fail_save BEFORE INSERT ON drafts BEGIN SELECT RAISE(ABORT, 'private write detail'); END",
    );
    final load = find.byType(TextField).first;
    await tester.enterText(load, '88');
    await tester.pumpAndSettle();
    final retry = find.widgetWithText(TextButton, 'Retry draft save');
    final copy = find.widgetWithText(
      OutlinedButton,
      'Use previous working set',
    );
    expect(find.textContaining('Draft could not be saved'), findsOneWidget);
    expect(find.textContaining('private write detail'), findsNothing);
    expect(tester.widget<OutlinedButton>(copy).onPressed, isNull);
    expect(tester.widget<TextField>(load).controller!.text, '88');
    expect(await repo.draft(setId), entry);

    await db.customStatement('DROP TRIGGER fail_save');
    writer.gate = release;
    final activate = tester.widget<TextButton>(retry).onPressed!;
    activate();
    activate();
    await tester.pump();
    expect(writer.entered.isCompleted, isTrue);
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    release.complete();
    await tester.pumpAndSettle();
    expect(retry, findsNothing);
    expect(tester.widget<OutlinedButton>(copy).onPressed, isNotNull);
    expect(await repo.draft(setId), {...entry, 'load': '88'});
    expect(writer.savedLoads, ['40', '88']);
    expect(await repo.workout(id), before);
    expect(await repo.pendingCount(), count);
  });

  testWidgets('a newer successful autosave supersedes an older failure', (
    tester,
  ) async {
    final writer = HeldDraftWrite();
    final db = TrainingDatabase(NativeDatabase.memory().interceptWith(writer));
    final repo = WorkoutRepository(db, owner);
    final release = Completer<void>();
    closeEditor(tester, repo, release);
    final (:setId, id: _) = await mountEditor(tester, repo);
    await db.customStatement(
      r'''CREATE TRIGGER fail_older BEFORE INSERT ON drafts
      WHEN json_extract(NEW.values_json, '$.load') = '80'
      BEGIN SELECT RAISE(ABORT, 'private write detail'); END''',
    );
    writer.gate = release;
    final load = find.byType(TextField).first;
    await tester.enterText(load, '80');
    await tester.pump();
    expect(writer.entered.isCompleted, isTrue);
    await tester.enterText(load, '85');
    release.complete();
    await tester.pumpAndSettle();

    expect(find.textContaining('Draft could not be saved'), findsNothing);
    expect(find.text('Retry draft save'), findsNothing);
    expect(await repo.draft(setId), {...entry, 'load': '85'});
  });
}
