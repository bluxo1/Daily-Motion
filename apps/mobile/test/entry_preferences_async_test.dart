import 'dart:async';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/design/theme.dart';
import 'package:daily_motion/features/entry_preferences_screen.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show owner;
import 'support/auth_fakes.dart' show ownerB;

class BarrierQuery extends Selectable<QueryRow> {
  final Selectable<QueryRow> actual;
  final PreferenceBarrierDatabase database;
  BarrierQuery(this.actual, this.database);
  @override
  Future<List<QueryRow>> get() async {
    if (database.failReads) {
      throw const FileSystemException('PRIVATE PREFERENCE READ');
    }
    final rows = await actual.get();
    if (database.holdReads) {
      if (!database.entered.isCompleted) database.entered.complete();
      await database.release.future;
    }
    return rows;
  }

  @override
  Stream<List<QueryRow>> watch() => actual.watch();
}

class PreferenceBarrierDatabase extends TrainingDatabase {
  bool holdReads = false, failReads = false, holdSaves = false;
  final entered = Completer<void>(), release = Completer<void>();
  final saveEntered = Completer<void>(), saveRelease = Completer<void>();
  PreferenceBarrierDatabase() : super(NativeDatabase.memory());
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
        ? BarrierQuery(actual, this)
        : actual;
  }

  @override
  Future<void> customStatement(String statement, [List<Object?>? args]) async {
    if (holdSaves && statement.startsWith('INSERT INTO entry_preferences')) {
      if (!saveEntered.isCompleted) saveEntered.complete();
      await saveRelease.future;
    }
    await super.customStatement(statement, args);
  }
}

void main() {
  Future<void> mount(
    WidgetTester tester,
    ProviderContainer container, {
    Widget? child,
  }) => tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: motionTheme(Brightness.light),
        home: child ?? const EntryPreferencesScreen(),
      ),
    ),
  );
  Future<(PreferenceBarrierDatabase, WorkoutRepository, ProviderContainer)>
  repository(String id) async {
    final db = PreferenceBarrierDatabase();
    final repo = WorkoutRepository(db, id);
    await repo.initialize();
    final c = ProviderContainer(
      overrides: [repositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(() async {
      db.holdReads = false;
      db.holdSaves = false;
      if (!db.release.isCompleted) db.release.complete();
      if (!db.saveRelease.isCompleted) db.saveRelease.complete();
      c.dispose();
      repo.dispose();
      await db.close();
    });
    return (db, repo, c);
  }

  testWidgets(
    'late old-owner preference read cannot populate a replacement owner route',
    (tester) async {
      final (a, ra, ca) = await repository(owner);
      final (b, rb, cb) = await repository(ownerB);
      await ra.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'lb',
        effortScale: 'rpe',
        focus: 'hypertrophy',
      );
      await rb.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'kg',
        effortScale: 'rir',
        focus: 'strength',
      );
      a.holdReads = true;
      await mount(tester, ca);
      await tester.pumpAndSettle();
      expect(a.entered.isCompleted, isTrue);
      await mount(tester, cb);
      await tester.pumpAndSettle();
      expect(find.text('Strength'), findsOneWidget);
      a.release.complete();
      await tester.pumpAndSettle();
      expect(find.text('Hypertrophy'), findsNothing);
      expect(find.text('Strength'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'navigation during a held save cannot change another owner or update disposed UI',
    (tester) async {
      final (a, ra, ca) = await repository(owner);
      final (b, rb, cb) = await repository(ownerB);
      await mount(tester, ca);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<String>, 'Training focus'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hypertrophy').last);
      await tester.pumpAndSettle();
      a.holdSaves = true;
      await tester.ensureVisible(find.text('Save on this device'));
      await tester.tap(find.text('Save on this device'));
      await tester.pumpAndSettle();
      expect(a.saveEntered.isCompleted, isTrue);
      await mount(tester, cb);
      await tester.pumpAndSettle();
      a.saveRelease.complete();
      await tester.pumpAndSettle();
      expect(find.text('Hypertrophy'), findsNothing);
      expect((await rb.entryPreferences()).revision, 0);
      expect((await ra.entryPreferences()).focus, 'hypertrophy');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'failed preference read hides fields, exposes sanitized retry and retains saved values',
    (tester) async {
      final (db, repo, c) = await repository(owner);
      await repo.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'lb',
        effortScale: 'rpe',
        focus: 'strength',
      );
      db.failReads = true;
      await mount(tester, c);
      await tester.pumpAndSettle();
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.textContaining('PRIVATE PREFERENCE READ'), findsNothing);
      expect(find.text('Retry preferences'), findsOneWidget);
      db.failReads = false;
      await tester.tap(find.text('Retry preferences'));
      await tester.pumpAndSettle();
      expect(find.text('Pounds (lb)'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
