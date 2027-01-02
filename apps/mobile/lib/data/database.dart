import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

@DriftDatabase(include: {'schema.drift'})
class TrainingDatabase extends _$TrainingDatabase {
  TrainingDatabase(super.executor);

  factory TrainingDatabase.open(File file) => TrainingDatabase(
    NativeDatabase.createInBackground(
      file,
      setup: (sqlite) {
        sqlite.execute('PRAGMA journal_mode=WAL;');
        sqlite.execute('PRAGMA synchronous=FULL;');
        sqlite.execute('PRAGMA foreign_keys=ON;');
        sqlite.execute('PRAGMA secure_delete=ON;');
      },
    ),
  );

  // Older readers assume an editor revision always identifies its template.
  static const currentSchemaVersion = 17;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => transaction(() async {
      await migrator.createAll();
      await customStatement('INSERT INTO recovery_state(singleton) VALUES(1)');
      await customStatement('PRAGMA user_version=$schemaVersion');
    }),
    onUpgrade: (migrator, from, to) => transaction(() async {
      if (from > to) {
        throw StateError(
          'A newer training database requires a compatible application.',
        );
      }
      if (from < 2) {
        await customStatement(
          'ALTER TABLE sessions ADD COLUMN branch_base INTEGER',
        );
        await customStatement(
          'ALTER TABLE outbox ADD COLUMN attempt_count INTEGER NOT NULL DEFAULT 0',
        );
        await customStatement('ALTER TABLE outbox ADD COLUMN last_error TEXT');
        await customStatement(
          'ALTER TABLE outbox ADD COLUMN request_digest TEXT',
        );
        await migrator.createTable(syncMetadata);
        await migrator.createTable(bootstrapStage);
        await migrator.createTable(bootstrapPages);
        // Preserve the base of every pre-migration pending branch.
        await customStatement(
          "UPDATE sessions SET branch_base=(SELECT origin_base FROM outbox WHERE session_id=sessions.id AND state != 'acknowledged' ORDER BY local_seq LIMIT 1)",
        );
      }
      if (from < 3) {
        await customStatement(
          'ALTER TABLE rest_timers ADD COLUMN monotonic_us INTEGER',
        );
        await customStatement(
          'ALTER TABLE rest_timers ADD COLUMN continuity_id TEXT',
        );
        await customStatement(
          'ALTER TABLE rest_timers ADD COLUMN uncertain INTEGER NOT NULL DEFAULT 0 CHECK(uncertain IN (0,1))',
        );
      }
      if (from < 4) {
        await customStatement(
          'ALTER TABLE outbox ADD COLUMN wire_version INTEGER NOT NULL DEFAULT 1 CHECK(wire_version IN (1,2))',
        );
        await customStatement(
          'ALTER TABLE outbox ADD COLUMN origin_context TEXT',
        );
        await customStatement(
          'ALTER TABLE outbox ADD COLUMN accepted_context TEXT',
        );
        await customStatement(
          'ALTER TABLE shadows ADD COLUMN recovery_context TEXT',
        );
        await migrator.createTable(recoveryState);
        await migrator.createTable(historicalReceipts);
        await customStatement(
          'INSERT INTO recovery_state(singleton) VALUES(1)',
        );
      }
      if (from < 5) {
        await customStatement(
          'CREATE UNIQUE INDEX local_identity_owner ON local_identity(owner_id)',
        );
        await migrator.createTable(routines);
        await migrator.createTable(workoutTemplates);
        await migrator.createTable(routineStarts);
      }
      if (from < 6) {
        await migrator.createTable(customExerciseDefinitions);
      }
      if (from < 7) {
        await migrator.createTable(routineSyncState);
        await migrator.createTable(routineMutations);
        await migrator.createTable(routineCloudTemplates);
        await customStatement(
          'INSERT INTO routine_sync_state(owner_id,routine_id) '
          'SELECT owner_id,id FROM routines',
        );
        // Preserve every immutable version and its original identity. Delivery
        // sequence is assigned independently from the device editor CAS token.
        final templates = await customSelect(
          'SELECT owner_id,routine_id,id FROM workout_templates '
          'ORDER BY owner_id,routine_id,local_revision',
        ).get();
        for (final template in templates) {
          await _journalRoutineTemplate(
            template.read<String>('owner_id'),
            template.read<String>('routine_id'),
            template.read<String>('id'),
          );
        }
      }
      if (from < 8) {
        await migrator.createTable(entryPreferences);
      }
      if (from < 9) {
        await migrator.createTable(workoutResolutions);
      }
      if (from < 10) {
        await migrator.createTable(accountTrainingPreferences);
      }
      if (from < 13) {
        await migrator.createTable(workoutNotes);
      }
      if (from < 14) {
        await migrator.createTable(workoutNoteSync);
      }
      if (from < 16) {
        await migrator.createTable(routineResolutions);
      }
      if (from < 17) {
        await migrator.alterTable(TableMigration(routineStarts));
        await migrator.createTable(routineDeletions);
      }
      // Drift updates its version after the callback. Persist it with the DDL
      // too, so process loss after commit cannot retry an already-applied ALTER.
      await customStatement('PRAGMA user_version=$to');
    }),
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys=ON;');
    },
  );

  /// Called only within the schema upgrade or routine save transaction. This
  /// journal has no upload path until a routine-capable contract is negotiated.
  Future<void> _journalRoutineTemplate(
    String owner,
    String routine,
    String template,
  ) async {
    await customStatement(
      'INSERT OR IGNORE INTO routine_sync_state(owner_id,routine_id) VALUES(?,?)',
      [owner, routine],
    );
    await customStatement(
      'INSERT INTO routine_mutations(mutation_id,owner_id,routine_id,local_sequence,template_id,predecessor_id,origin_base,base_template_id) '
      'SELECT ?, '
      'owner_id,routine_id,local_sequence+1,?, '
      '(SELECT mutation_id FROM routine_mutations m WHERE m.owner_id=s.owner_id '
      "AND m.routine_id=s.routine_id AND m.local_sequence=s.local_sequence AND m.state!='acknowledged'), "
      "s.server_revision,json_extract(s.server_shadow,'\$.current_template_id') "
      'FROM routine_sync_state s WHERE owner_id=? AND routine_id=?',
      [const Uuid().v4(), template, owner, routine],
    );
    await customStatement(
      'UPDATE routine_sync_state SET local_sequence=local_sequence+1 WHERE owner_id=? AND routine_id=?',
      [owner, routine],
    );
  }

  Future<void> journalRoutineTemplate(
    String owner,
    String routine,
    String template,
  ) => transaction(() => _journalRoutineTemplate(owner, routine, template));
}
