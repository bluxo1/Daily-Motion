import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:drift/native.dart';

Future<void> boundary() async {
  stdout.writeln('KILL_BOUNDARY');
  await stdout.flush();
  stdin.readLineSync();
  throw StateError('Unexpected worker continuation');
}

class PausedPreferences extends TrainingDatabase {
  final String action;
  final bool pause;
  PausedPreferences(File file, this.action, this.pause)
    : super(
        NativeDatabase.createInBackground(
          file,
          setup: (sqlite) => sqlite.execute(
            'PRAGMA journal_mode=WAL; PRAGMA synchronous=FULL; PRAGMA foreign_keys=ON;',
          ),
        ),
      );
  @override
  Future<void> customStatement(String statement, [List<Object?>? args]) async {
    await super.customStatement(statement, args);
    if (pause &&
        (action == 'upgrade' &&
                statement.startsWith('CREATE TABLE') &&
                statement.contains('entry_preferences') ||
            action == 'save' &&
                statement.startsWith('INSERT INTO entry_preferences'))) {
      await boundary();
    }
  }
}

Future<void> main(List<String> args) async {
  final file = File(args[0]);
  final action = args[1];
  final stage = args[2];
  if (!['upgrade', 'save'].contains(action) ||
      !['before', 'during', 'after'].contains(stage)) {
    throw ArgumentError('Invalid owned test boundary');
  }
  stdout.writeln('SEEDED ${jsonEncode({'process_id': pid})}');
  if (stage == 'before') {
    await boundary();
  }
  final db = PausedPreferences(file, action, stage == 'during');
  final repo = WorkoutRepository(db, '20000000-0000-4000-8000-000000000001');
  await repo.initialize();
  if (action == 'save') {
    await repo.saveLocalEntryPreferences(
      expectedRevision: 0,
      unit: 'lb',
      effortScale: 'rpe',
      focus: 'strength',
    );
  }
  await boundary();
}
