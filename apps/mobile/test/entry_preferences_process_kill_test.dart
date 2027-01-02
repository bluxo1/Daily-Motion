@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart' as sql;

import 'entry_preferences_migration_test.dart' show seedSeven;
import 'exercise_catalog_migration_test.dart' show frozenRows;
import 'repository_test.dart' show owner;
import 'support/owned_fixture.dart';

void main() {
  for (final action in ['upgrade', 'save']) {
    for (final stage in ['before', 'during', 'after']) {
      test(
        'hard OS kill $stage preference $action preserves atomic state and frozen training',
        () async {
          final directory = await Directory.systemTemp.createTemp(
            'preferences-kill-',
          );
          final file = File('${directory.path}/owner.sqlite');
          seedSeven(file);
          if (action == 'save') {
            final db = TrainingDatabase.open(file);
            final repo = WorkoutRepository(db, owner);
            await repo.initialize();
            repo.dispose();
            await db.close();
          }
          final before = frozenRows(file);
          final lock = await File(
            path.join('.dart_tool', 'process-kill-worker.lock'),
          ).open(mode: FileMode.append);
          Process? process;
          int? worker;
          var exited = false;
          StreamSubscription<String>? output, errors;
          final errorText = StringBuffer();
          final boundary = Completer<void>();
          final stdoutDone = Completer<void>(), stderrDone = Completer<void>();
          try {
            await lock.lock(FileLock.blockingExclusive);
            final sdk =
                Platform.environment['FLUTTER_ROOT'] ??
                path.join(
                  Directory.current.parent.parent.path,
                  '.tools',
                  'flutter',
                );
            final dart =
                Platform.environment['DM_DART_EXECUTABLE'] ??
                path.join(
                  sdk,
                  'bin',
                  'cache',
                  'dart-sdk',
                  'bin',
                  Platform.isWindows ? 'dart.exe' : 'dart',
                );
            process = await Process.start(dart, [
              'run',
              'test/support/entry_preferences_kill_worker.dart',
              file.path,
              action,
              stage,
            ]);
            output = process.stdout
                .transform(utf8.decoder)
                .transform(const LineSplitter())
                .listen((line) {
                  if (line.startsWith('SEEDED ')) {
                    worker =
                        (jsonDecode(line.substring(7)) as Map)['process_id']
                            as int;
                  }
                  if (line == 'KILL_BOUNDARY' && !boundary.isCompleted) {
                    boundary.complete();
                  }
                }, onDone: stdoutDone.complete);
            errors = process.stderr
                .transform(utf8.decoder)
                .listen(errorText.write, onDone: stderrDone.complete);
            final exit = process.exitCode.then((code) {
              exited = true;
              if (!boundary.isCompleted) {
                boundary.completeError(
                  StateError('Worker failed $code: $errorText'),
                );
              }
              return code;
            });
            await boundary.future.timeout(const Duration(seconds: 90));
            expect(worker, isNotNull);
            expect(worker, isNot(pid));
            expect(Process.killPid(worker!, ProcessSignal.sigkill), isTrue);
            await exit.timeout(const Duration(seconds: 10));
            await Future.wait([stdoutDone.future, stderrDone.future])
                .timeout(const Duration(seconds: 10));
            final raw = sql.sqlite3.open(file.path);
            try {
              expect(
                raw.select('PRAGMA integrity_check').single.values.single,
                'ok',
              );
              expect(raw.select('PRAGMA foreign_key_check'), isEmpty);
              expect(
                raw.select('PRAGMA user_version').single.values.single,
                action == 'save' || stage == 'after'
                    ? TrainingDatabase.currentSchemaVersion
                    : 7,
              );
            } finally {
              raw.close();
            }
            final after = frozenRows(file);
            if (action == 'save' || stage == 'after') {
              expect(after['routine_deletions'], isEmpty);
              if (!before.containsKey('routine_deletions')) {
                after.remove('routine_deletions');
              }
              expect(after['routine_resolutions'], isEmpty);
              if (!before.containsKey('routine_resolutions')) {
                after.remove('routine_resolutions');
              }
              expect(after['workout_note_sync'], isEmpty);
              if (!before.containsKey('workout_note_sync')) {
                after.remove('workout_note_sync');
              }
              expect(after['workout_notes'], isEmpty);
              if (!before.containsKey('workout_notes')) {
                after.remove('workout_notes');
              }
              expect(after['account_training_preferences'], isEmpty);
              if (!before.containsKey('account_training_preferences')) {
                after.remove('account_training_preferences');
              }
              expect(after['workout_resolutions'], isEmpty);
              if (!before.containsKey('workout_resolutions')) {
                after.remove('workout_resolutions');
              }
              final preferences = after.remove('entry_preferences') as List;
              expect(
                preferences,
                action == 'save' && stage == 'after' ? hasLength(1) : isEmpty,
              );
              before.remove('entry_preferences');
            }
            expect(after, before);
            final db = TrainingDatabase.open(file);
            final repo = WorkoutRepository(db, owner);
            try {
              await repo.initialize();
              final selected = await repo.entryPreferences();
              expect(
                selected.unit,
                action == 'save' && stage == 'after' ? 'lb' : isNull,
              );
              expect(
                selected.revision,
                action == 'save' && stage == 'after' ? 1 : 0,
              );
            } finally {
              repo.dispose();
              await db.close();
            }
          } finally {
            if (!exited) {
              if (worker != null && worker != pid) {
                Process.killPid(worker!, ProcessSignal.sigkill);
              }
              process?.kill(ProcessSignal.sigkill);
            }
            await output?.cancel();
            await errors?.cancel();
            await lock.unlock();
            await lock.close();
            await deleteOwnedTemporaryDirectory(directory, 'preferences-kill-');
          }
        },
      );
    }
  }
}
