import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/entry_preferences.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'exercise_catalog_migration_test.dart' show frozenRows;
import 'repository_test.dart' show owner, create, recordPayload;
import 'support/auth_fakes.dart' show ownerB;
import 'support/owned_fixture.dart';

void main() {
  late Directory directory;
  late File file;
  late TrainingDatabase db;
  late WorkoutRepository repo;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('entry-preferences-');
    file = File('${directory.path}/owner.sqlite');
    db = TrainingDatabase(NativeDatabase(file));
    repo = WorkoutRepository(db, owner);
    await repo.initialize();
  });
  tearDown(() async {
    repo.dispose();
    await db.close();
    await deleteOwnedTemporaryDirectory(directory, 'entry-preferences-');
  });

  for (final disableFirst in [false, true]) {
    test(
      'preference save racing disable leaves no private row: disableFirst=$disableFirst',
      () async {
        Future<Object> save() => repo
            .saveLocalEntryPreferences(
              expectedRevision: 0,
              unit: 'lb',
              effortScale: 'rpe',
              focus: 'hypertrophy',
            )
            .then<Object>((v) => v, onError: (Object e) => e);
        Future<Object> disable() =>
            repo.disableRemoteAccount().then<Object>((_) => 'disabled');
        await Future.wait(
          disableFirst ? [disable(), save()] : [save(), disable()],
        );
        expect(
          await db.customSelect('SELECT * FROM entry_preferences').get(),
          isEmpty,
        );
        expect(await repo.remoteDisabled(), isTrue);
        await expectLater(
          repo.saveLocalEntryPreferences(
            expectedRevision: 0,
            unit: 'kg',
            effortScale: null,
            focus: null,
          ),
          throwsA(isA<WorkoutValidation>()),
        );
      },
    );
  }

  test('unset is not a confirmed kg, focus or effort choice; CAS and idempotent no-op survive reopen', () async {
    final initial = await repo.entryPreferences();
    expect(initial.revision, 0);
    expect(initial.unit, isNull);
    expect(initial.focus, isNull);
    expect(initial.effortScale, isNull);
    final selected = await repo.saveLocalEntryPreferences(
      expectedRevision: 0,
      unit: 'lb',
      effortScale: 'rpe',
      focus: 'hypertrophy',
    );
    expect(selected.revision, 1);
    expect(
      (await repo.saveLocalEntryPreferences(
        expectedRevision: 1,
        unit: 'lb',
        effortScale: 'rpe',
        focus: 'hypertrophy',
      )).revision,
      1,
    );
    repo.dispose();
    await db.close();
    db = TrainingDatabase.open(file);
    repo = WorkoutRepository(db, owner);
    await repo.initialize();
    expect((await repo.entryPreferences()).unit, 'lb');
    expect((await repo.entryPreferences()).focus, 'hypertrophy');
    await expectLater(
      repo.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'kg',
        effortScale: 'rir',
        focus: 'strength',
      ),
      throwsA(isA<EntryPreferenceConflict>()),
    );
    expect((await repo.entryPreferences()).unit, 'lb');
  });

  test(
    'two concurrent local editors cannot both save the same revision',
    () async {
      final results = await Future.wait([
        repo
            .saveLocalEntryPreferences(
              expectedRevision: 0,
              unit: 'kg',
              effortScale: null,
              focus: 'strength',
            )
            .then<Object>((v) => v, onError: (Object e) => e),
        repo
            .saveLocalEntryPreferences(
              expectedRevision: 0,
              unit: 'lb',
              effortScale: null,
              focus: 'hypertrophy',
            )
            .then<Object>((v) => v, onError: (Object e) => e),
      ]);
      expect(results.whereType<LocalEntryPreferences>(), hasLength(1));
      expect(results.whereType<EntryPreferenceConflict>(), hasLength(1));
      expect((await repo.entryPreferences()).revision, 1);
    },
  );

  test('preference changes preserve exact historical measurements, active work, draft, frozen bytes and all unrelated rows', () async {
    final id = await create(repo);
    final state = (await repo.workout(id))!;
    await repo.commit(id, 'record_set', recordPayload(state));
    await repo.commit(id, 'complete_session', {});
    final active = await repo.startFoundationWorkout();
    final next = (await repo.workout(active))!;
    await repo.saveDraft(allSets(next).first['set_id'] as String, {
      'unit': 'kg',
      'load': '0.000001',
      'reps': '8',
    });
    final frozen = await repo.prepareHead(id);
    final before = frozenRows(file)..remove('entry_preferences');
    await repo.saveLocalEntryPreferences(
      expectedRevision: 0,
      unit: 'lb',
      effortScale: 'rpe',
      focus: 'strength',
    );
    expect(frozenRows(file)..remove('entry_preferences'), before);
    expect(await repo.prepareHead(id), frozen);
    expect(
      allSets((await repo.workout(id))!).first['observation']['actual']['load'],
      {'value': '60', 'unit': 'kg', 'basis': 'total_external'},
    );
  });

  test('wrong owner, sign-out lock and authoritative disable never expose or resurrect preferences', () async {
    await repo.saveLocalEntryPreferences(
      expectedRevision: 0,
      unit: 'lb',
      effortScale: null,
      focus: 'strength',
    );
    final other = WorkoutRepository(db, ownerB);
    await expectLater(
      other.entryPreferences(),
      throwsA(isA<WorkoutValidation>()),
    );
    await expectLater(
      other.saveLocalEntryPreferences(
        expectedRevision: 1,
        unit: 'kg',
        effortScale: null,
        focus: null,
      ),
      throwsA(isA<WorkoutValidation>()),
    );
    other.dispose();
    await db.customStatement('UPDATE local_identity SET locked=1');
    await expectLater(
      repo.entryPreferences(),
      throwsA(isA<WorkoutValidation>()),
    );
    await repo.unlockVerifiedOwner(owner);
    expect((await repo.entryPreferences()).unit, 'lb');
    await repo.disableRemoteAccount();
    expect(
      await db.customSelect('SELECT * FROM entry_preferences').get(),
      isEmpty,
    );
    await expectLater(
      repo.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'kg',
        effortScale: null,
        focus: null,
      ),
      throwsA(isA<WorkoutValidation>()),
    );
  });

  for (final (unit, scale, focus) in [
    ('stone', null, null),
    ('kg', 'effort', null),
    ('kg', 'rir', 'unknown'),
    ('', null, null),
  ]) {
    test(
      'unsupported preference $unit/$scale/$focus fails without writes',
      () async {
        final before = frozenRows(file);
        await expectLater(
          repo.saveLocalEntryPreferences(
            expectedRevision: 0,
            unit: unit,
            effortScale: scale,
            focus: focus,
          ),
          throwsA(isA<FormatException>()),
        );
        expect(frozenRows(file), before);
      },
    );
  }

  test('transaction failure preserves the established choices and every workout byte', () async {
    await repo.saveLocalEntryPreferences(
      expectedRevision: 0,
      unit: 'kg',
      effortScale: 'rir',
      focus: 'strength',
    );
    final before = frozenRows(file);
    await db.customStatement(
      "CREATE TRIGGER reject_preferences BEFORE UPDATE ON entry_preferences BEGIN SELECT RAISE(ABORT,'PRIVATE DATABASE DETAIL'); END",
    );
    await expectLater(
      repo.saveLocalEntryPreferences(
        expectedRevision: 1,
        unit: 'lb',
        effortScale: 'rpe',
        focus: 'hypertrophy',
      ),
      throwsA(anything),
    );
    expect(frozenRows(file), before);
    await db.customStatement('DROP TRIGGER reject_preferences');
    expect(
      (await repo.saveLocalEntryPreferences(
        expectedRevision: 1,
        unit: 'lb',
        effortScale: 'rpe',
        focus: 'hypertrophy',
      )).revision,
      2,
    );
  });

  test(
    'unsupported stored values are refused without reinterpretation or repair',
    () async {
      await repo.saveLocalEntryPreferences(
        expectedRevision: 0,
        unit: 'kg',
        effortScale: null,
        focus: 'strength',
      );
      await db.customStatement('PRAGMA ignore_check_constraints=ON');
      await db.customStatement(
        "UPDATE entry_preferences SET focus='unknown-future-value'",
      );
      final before = frozenRows(file);
      await expectLater(
        repo.entryPreferences(),
        throwsA(isA<FormatException>()),
      );
      await expectLater(
        repo.saveLocalEntryPreferences(
          expectedRevision: 1,
          unit: 'lb',
          effortScale: null,
          focus: null,
        ),
        throwsA(isA<FormatException>()),
      );
      expect(frozenRows(file), before);
    },
  );
}
