import 'dart:async';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/entry_preferences_screen.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class HeldRead extends Selectable<QueryRow> {
  final Selectable<QueryRow> actual;
  final RetryDatabase db;
  HeldRead(this.actual, this.db);
  @override
  Future<List<QueryRow>> get() async {
    if (db.fail) throw StateError('controlled initial read failure');
    final call = ++db.calls;
    final rows = await actual.get();
    if (call == 1) {
      db.firstEntered.complete();
      await db.firstRelease.future;
    }
    if (call == 2) {
      db.secondEntered.complete();
      await db.secondRelease.future;
    }
    return rows;
  }

  @override
  Stream<List<QueryRow>> watch() => actual.watch();
}

class RetryDatabase extends TrainingDatabase {
  RetryDatabase() : super(NativeDatabase.memory());
  bool fail = true;
  int calls = 0;
  final firstEntered = Completer<void>(),
      firstRelease = Completer<void>(),
      secondEntered = Completer<void>(),
      secondRelease = Completer<void>();
  @override
  Selectable<QueryRow> customSelect(
    String query, {
    List<Variable> variables = const [],
    Set<ResultSetImplementation> readsFrom = const {},
  }) {
    final actual = super.customSelect(
      query,
      variables: variables,
      readsFrom: readsFrom,
    );
    return query.contains('FROM entry_preferences')
        ? HeldRead(actual, this)
        : actual;
  }
}

void main() {
  testWidgets('repeated read retry cannot replace a newer unsaved selection', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = RetryDatabase();
    final repo = WorkoutRepository(db, '20000000-0000-4000-8000-000000000001');
    await repo.initialize();
    Future<void>? first, second;
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [repositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: EntryPreferencesScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final retry =
          tester
                  .widget<TextButton>(
                    find.widgetWithText(TextButton, 'Retry preferences'),
                  )
                  .onPressed!
              as Future<void> Function();
      db.fail = false;
      first = retry();
      second = retry();
      await db.firstEntered.future;
      db.firstRelease.complete();
      await first;
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          DropdownButtonFormField<String>,
          'Default load unit',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pounds (lb)').last);
      await tester.pumpAndSettle();
      expect(find.text('Pounds (lb)'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save on this device'),
            )
            .onPressed,
        isNotNull,
      );
      db.secondRelease.complete();
      await second;
      await tester.pumpAndSettle();
      expect(find.text('Pounds (lb)'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save on this device'),
            )
            .onPressed,
        isNotNull,
      );
      expect(db.calls, 1);
      expect(tester.takeException(), isNull);
    } finally {
      if (!db.firstRelease.isCompleted) db.firstRelease.complete();
      if (!db.secondRelease.isCompleted) db.secondRelease.complete();
      await first;
      await second;
      await tester.pumpWidget(const SizedBox());
      await db.close();
    }
  });
}
