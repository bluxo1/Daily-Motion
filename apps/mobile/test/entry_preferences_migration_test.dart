import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import 'exercise_catalog_migration_test.dart'
    show seedFrozenFive, frozenRows, template;
import 'exercise_catalog_repository_test.dart' show customDefinition;
import 'repository_test.dart' show owner, fixture, recordPayload;
import 'routine_repository_test.dart' show routineId, routinePlan;
import 'support/owned_fixture.dart';

void seedSeven(File file) {
  final bytes = File('test/support/schema_v7.sql').readAsBytesSync();
  expect(
    sha256.convert(bytes).toString(),
    '382ed7ddd5ca530bf117144c2c2600f5ecd8d653dc156a288b6058c468e86aff',
  );
  seedFrozenFive(file);
  final raw = sql.sqlite3.open(file.path);
  try {
    raw.execute('PRAGMA foreign_keys=ON');
    raw.execute('BEGIN IMMEDIATE');
    final source = utf8.decode(bytes);
    raw.execute(
      'CREATE TABLE custom_exercise_definitions${source.split('CREATE TABLE custom_exercise_definitions').last.split('-- Routine editor').first}',
    );
    raw.execute('-- Routine editor${source.split('-- Routine editor').last}');
    final custom = customDefinition();
    raw.execute('INSERT INTO custom_exercise_definitions VALUES(?,?,?,?)', [
      owner,
      custom.variantId,
      1,
      jsonEncode(custom.json),
    ]);
    raw.execute(
      'INSERT INTO routine_sync_state(owner_id,routine_id,local_sequence) VALUES(?,?,2)',
      [owner, routineId],
    );
    const mutation = '70000000-0000-4000-8000-000000000001';
    final plan = routinePlan().json;
    raw.execute('UPDATE workout_templates SET prescription=? WHERE id=?', [
      canonicalJson(plan),
      template,
    ]);
    final body = canonicalJson({
      'mutation_id': mutation,
      'installation_id': fixture()['installation_id'],
      'aggregate_type': 'routine',
      'aggregate_id': routineId,
      'expected_revision': 0,
      'command': 'create_routine',
      'occurred_at': '2026-10-29T12:00:00Z',
      'recorded_at': '2026-10-29T12:00:00Z',
      'payload': {
        'template_id': template,
        'predecessor_template_id': null,
        'prescription': plan,
      },
    });
    validateTransport('RoutineOperation', jsonDecode(body) as Json);
    raw.execute(
      'INSERT INTO routine_mutations(mutation_id,owner_id,routine_id,local_sequence,template_id,frozen_body,request_digest) VALUES(?,?,?,1,?,?,?)',
      [
        mutation,
        owner,
        routineId,
        template,
        body,
        sha256.convert(utf8.encode(body)).toString(),
      ],
    );
    const nextTemplate = 'd0203000-0000-4000-8000-000000000099';
    raw.execute('INSERT INTO workout_templates VALUES(?,?,?,2,?)', [
      nextTemplate,
      owner,
      routineId,
      canonicalJson(routinePlan(name: 'Historical second version').json),
    ]);
    raw.execute(
      'UPDATE routines SET current_template_id=?,local_revision=2 WHERE id=?',
      [nextTemplate, routineId],
    );
    raw.execute(
      'INSERT INTO routine_mutations(mutation_id,owner_id,routine_id,local_sequence,template_id,predecessor_id) VALUES(?,?,?,2,?,?)',
      [
        '70000000-0000-4000-8000-000000000099',
        owner,
        routineId,
        nextTemplate,
        mutation,
      ],
    );
    // Reachable completed observations, produced by the real unchanged reducer.
    final op = fixture();
    op['aggregate_id'] = '90000000-0000-4000-8000-000000000001';
    for (final (i, e)
        in (op['payload']['exercises'] as List).cast<Json>().indexed) {
      e['session_exercise_id'] =
          '90000000-0000-4000-8000-${(100 + i).toString().padLeft(12, '0')}';
      for (final (j, s) in (e['sets'] as List).cast<Json>().indexed) {
        s['set_id'] =
            '90000000-0000-4000-8000-${(200 + i * 100 + j).toString().padLeft(12, '0')}';
      }
    }
    var completed = applyOperation(null, op)!;
    completed = applyOperation(completed, {
      ...op,
      'command': 'record_set',
      'payload': recordPayload(completed),
    })!;
    completed = applyOperation(completed, {
      ...op,
      'command': 'complete_session',
      'payload': <String, dynamic>{},
    })!;
    raw.execute('INSERT INTO sessions(id,metadata,local_seq) VALUES(?,?,3)', [
      completed['aggregate_id'],
      canonicalJson(copyJson(completed)..remove('exercises')),
    ]);
    for (final (i, e)
        in (completed['exercises'] as List).cast<Json>().indexed) {
      raw.execute(
        'INSERT INTO exercises(id,session_id,ordinal,definition) VALUES(?,?,?,?)',
        [
          e['session_exercise_id'],
          completed['aggregate_id'],
          i,
          canonicalJson(copyJson(e)..remove('sets')),
        ],
      );
      for (final (j, s) in (e['sets'] as List).cast<Json>().indexed) {
        raw.execute(
          'INSERT INTO workout_sets(id,exercise_id,ordinal,prescription,observation) VALUES(?,?,?,?,?)',
          [
            s['set_id'],
            e['session_exercise_id'],
            j,
            canonicalJson(copyJson(s)..remove('observation')),
            s['observation'] == null
                ? null
                : canonicalJson(s['observation'] as Json),
          ],
        );
      }
    }
    raw.execute('INSERT INTO historical_receipts VALUES(?,?)', [
      '70000000-0000-4000-8000-000000000002',
      '{"historical":"retained"}',
    ]);
    raw.execute('PRAGMA user_version=7');
    raw.execute('COMMIT');
    expect(raw.select('PRAGMA foreign_key_check'), isEmpty);
  } finally {
    raw.close();
  }
}

class FaultPreferencesDatabase extends TrainingDatabase {
  final String boundary;
  FaultPreferencesDatabase(File file, this.boundary)
    : super(NativeDatabase(file));
  @override
  Future<void> customStatement(String statement, [List<Object?>? args]) async {
    final ddl =
        statement.startsWith('CREATE TABLE') &&
        statement.contains('entry_preferences');
    if (boundary == 'before' && ddl) {
      throw const FileSystemException('Controlled before DDL fault');
    }
    await super.customStatement(statement, args);
    if (boundary == 'during' && ddl ||
        boundary == 'after' &&
            statement == 'PRAGMA user_version=$schemaVersion') {
      throw const FileSystemException('Controlled migration transaction fault');
    }
  }
}

void main() {
  late Directory directory;
  late File file;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('preferences-migration-');
    file = File('${directory.path}/owner.sqlite');
    seedSeven(file);
  });
  tearDown(
    () async =>
        deleteOwnedTemporaryDirectory(directory, 'preferences-migration-'),
  );
  test('byte-frozen schema7 preserves all rows, identities, custom definitions, frozen requests, draft, timer and recovery metadata', () async {
    final before = frozenRows(file);
    final db = TrainingDatabase.open(file);
    final repo = WorkoutRepository(db, owner);
    try {
      await repo.initialize();
      expect((await repo.entryPreferences()).revision, 0);
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
      expect(
        (await db.customSelect('PRAGMA user_version').getSingle())
            .data
            .values
            .single,
        db.schemaVersion,
      );
    } finally {
      repo.dispose();
      await db.close();
    }
    final after = frozenRows(file);
    expect(after.remove('routine_deletions'), isEmpty);
    expect(after.remove('routine_resolutions'), isEmpty);
    expect(after.remove('workout_note_sync'), isEmpty);
    expect(after.remove('workout_notes'), isEmpty);
    expect(after.remove('account_training_preferences'), isEmpty);
    expect(after.remove('workout_resolutions'), isEmpty);
    expect(after.remove('entry_preferences'), isEmpty);
    expect(after, before);
  });
  for (final boundary in ['before', 'during', 'after']) {
    test(
      'schema7 failure $boundary new DDL rolls back version/rows and safely reopens',
      () async {
        final before = frozenRows(file);
        final db = FaultPreferencesDatabase(file, boundary);
        final repo = WorkoutRepository(db, owner);
        try {
          await expectLater(
            repo.initialize(),
            throwsA(isA<FileSystemException>()),
          );
        } finally {
          repo.dispose();
          await db.close();
        }
        expect(frozenRows(file), before);
        final raw = sql.sqlite3.open(file.path);
        expect(raw.select('PRAGMA user_version').single.values.single, 7);
        expect(raw.select('PRAGMA integrity_check').single.values.single, 'ok');
        raw.close();
        final retry = TrainingDatabase.open(file);
        final restored = WorkoutRepository(retry, owner);
        try {
          await restored.initialize();
          expect((await restored.entryPreferences()).unit, isNull);
        } finally {
          restored.dispose();
          await retry.close();
        }
        final after = frozenRows(file);
        expect(after.remove('routine_deletions'), isEmpty);
        expect(after.remove('routine_resolutions'), isEmpty);
        expect(after.remove('workout_note_sync'), isEmpty);
        expect(after.remove('workout_notes'), isEmpty);
        expect(after.remove('account_training_preferences'), isEmpty);
        expect(after.remove('workout_resolutions'), isEmpty);
        expect(after.remove('entry_preferences'), isEmpty);
        expect(after, before);
      },
    );
  }
}
