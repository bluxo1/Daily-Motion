part of 'workout_repository.dart';

// SQLite text keys must use the same canonical spelling as workout UUIDs.
bool _isRoutineUuid(String value) =>
    value == value.toLowerCase() && Uuid.isValidUUID(fromString: value);

const _routineProjection =
    'SELECT r.id,r.current_template_id,r.local_revision,'
    't.local_revision AS template_revision,t.prescription,EXISTS('
    'SELECT 1 FROM routine_resolutions a WHERE a.owner_id=r.owner_id '
    'AND a.routine_id=r.id AND a.local_revision=r.local_revision-1 '
    'AND a.cloud_template_id=r.current_template_id '
    "AND a.decision IN ('keepRemote','saveBoth')) AS reviewed_selection "
    'FROM routines r LEFT JOIN workout_templates t ON '
    't.owner_id=r.owner_id AND t.routine_id=r.id AND t.id=r.current_template_id ';

/// Local planning shares the existing owner lock/disable guard and database.
/// Routine revisions are local CAS tokens, not sync revisions or receipts.
extension LocalRoutines on WorkoutRepository {
  SavedRoutine _decodeRoutine(QueryRow row) {
    final templateRevision = row.readNullable<int>('template_revision');
    final editorRevision = row.read<int>('local_revision');
    require(
      templateRevision != null &&
          (templateRevision == editorRevision ||
              templateRevision < editorRevision &&
                  row.read<int>('reviewed_selection') == 1) &&
          row.readNullable<String>('prescription') != null,
      'The saved routine could not be read safely. Its data has been retained.',
    );
    return SavedRoutine(
      ownerId: ownerId,
      id: row.read<String>('id'),
      templateId: row.read<String>('current_template_id'),
      localRevision: editorRevision,
      plan: RoutinePlan.fromJson(
        jsonDecode(row.read<String>('prescription')) as Json,
      ),
    );
  }

  Future<SavedRoutine?> _routine(String id) async {
    final row = await db
        .customSelect(
          '${_routineProjection}WHERE r.owner_id=? AND r.id=?',
          variables: [Variable(ownerId), Variable(id)],
        )
        .getSingleOrNull();
    return row == null ? null : _decodeRoutine(row);
  }

  Future<SavedRoutine?> routine(String id) => db.transaction(() async {
    await _guard();
    return _routine(id);
  });

  Future<List<SavedRoutine>> routines() => db.transaction(() async {
    await _guard();
    final rows = await db
        .customSelect(
          "${_routineProjection}WHERE r.owner_id=? AND NOT EXISTS (SELECT 1 FROM routine_deletions d WHERE d.owner_id=r.owner_id AND d.routine_id=r.id AND d.status='pending') ORDER BY r.rowid DESC",
          variables: [Variable(ownerId)],
        )
        .get();
    return [for (final row in rows) _decodeRoutine(row)];
  });

  Future<SavedRoutine> saveRoutine({
    required String id,
    required int expectedRevision,
    required RoutinePlan plan,
  }) async {
    final watch = Stopwatch()..start();
    var changed = false;
    final saved = await db.transaction(() async {
      await _guard();
      require(_isRoutineUuid(id), 'Use a stable lowercase routine UUID.');
      require(expectedRevision >= 0, 'Invalid local routine revision.');
      await _requireRoutineAvailable(id);
      final current = await _routine(id);
      final encoded = canonicalJson(plan.json);
      // An unchanged save and a response-loss retry do not publish new versions.
      if (current != null &&
          canonicalJson(current.plan.json) == encoded &&
          (current.localRevision == expectedRevision ||
              current.localRevision == expectedRevision + 1)) {
        return current;
      }
      require(
        (current?.localRevision ?? 0) == expectedRevision,
        'This routine changed in another editor. Reload before saving; your draft is retained.',
      );
      await _writeRoutineTemplate(id, current, encoded);
      changed = true;
      return (await _routine(id))!;
    });
    watch.stop();
    if (changed) _signalCommit(watch.elapsed);
    return saved;
  }

  Future<void> _writeRoutineTemplate(
    String id,
    SavedRoutine? current,
    String prescription,
  ) async {
    if (current == null) {
      await _guardRoutineIdentity(id, id, root: true);
      await db.customStatement(
        'INSERT INTO routines(id,owner_id,local_revision) VALUES(?,?,0)',
        [id, ownerId],
      );
    }
    final revision = (current?.localRevision ?? 0) + 1;
    final template = newId();
    require(_isRoutineUuid(template), 'Use a stable lowercase template UUID.');
    await db.customStatement(
      'INSERT INTO workout_templates(id,owner_id,routine_id,local_revision,prescription) VALUES(?,?,?,?,?)',
      [template, ownerId, id, revision, prescription],
    );
    await db.customStatement(
      'UPDATE routines SET current_template_id=?,local_revision=? WHERE owner_id=? AND id=?',
      [template, revision, ownerId, id],
    );
    await db.journalRoutineTemplate(ownerId, id, template);
  }

  /// Caller retains the same attempt UUID until its result is known. The
  /// durable binding survives restart, routine edits and session completion.
  Future<String> startRoutine({
    required String routineId,
    required String templateId,
    required String attemptId,
    String? timezone,
  }) async {
    final watch = Stopwatch()..start();
    var created = false;
    final id = await db.transaction(() async {
      await _guard();
      require(timezone != null, 'Choose the workout timezone before starting.');
      require(_isRoutineUuid(attemptId), 'Use a stable lowercase start UUID.');
      require(
        _isRoutineUuid(routineId) && _isRoutineUuid(templateId),
        'Use the saved lowercase routine and template UUIDs.',
      );
      final prior = await db
          .customSelect(
            'SELECT * FROM routine_starts WHERE owner_id=? AND attempt_id=?',
            variables: [Variable(ownerId), Variable(attemptId)],
          )
          .getSingleOrNull();
      if (prior != null) {
        require(
          prior.read<String>('routine_id') == routineId &&
              prior.read<String>('template_id') == templateId &&
              prior.read<String>('timezone') == timezone,
          'This start identity belongs to a different request.',
        );
        final id = prior.read<String>('session_id');
        require(
          await _read(id) != null,
          'This workout was removed. The start cannot be replayed.',
        );
        return id;
      }
      await _requireRoutineAvailable(routineId);
      final current = await _routine(routineId);
      require(
        current != null && current.templateId == templateId,
        'The routine changed. Reload before starting a workout.',
      );
      final payload = current!.plan.json..['timezone'] = timezone;
      final ids = <String, String>{};
      for (final exercise in (payload['exercises'] as List).cast<Json>()) {
        final id = newId();
        ids[exercise['session_exercise_id'] as String] = id;
        exercise['session_exercise_id'] = id;
        for (final item in (exercise['sets'] as List).cast<Json>()) {
          item['set_id'] = newId();
        }
      }
      final groups = workoutSupersets(payload);
      for (final group in groups) {
        group['exercise_ids'] = [
          for (final id in group['exercise_ids'] as List) ids[id]!,
        ];
      }
      final session = newId();
      // Existing validation, active-session guard, working state and outbox stay
      // together with the start receipt. No network or provider action occurs.
      await _commit(session, current.plan.startCommand, payload, notify: false);
      await db.customStatement(
        'INSERT INTO routine_starts(attempt_id,owner_id,routine_id,template_id,timezone,session_id) VALUES(?,?,?,?,?,?)',
        [attemptId, ownerId, routineId, templateId, timezone, session],
      );
      created = true;
      return session;
    });
    watch.stop();
    if (created) _signalCommit(watch.elapsed);
    return id;
  }
}
