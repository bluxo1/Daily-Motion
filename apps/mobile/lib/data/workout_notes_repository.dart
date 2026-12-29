part of 'workout_repository.dart';

const workoutNoteLimit = 1000;

class WorkoutNote {
  final String? body;
  final int revision;

  final Json? cloud;
  final bool enabled;
  final bool pending;
  final bool conflicted;

  const WorkoutNote(
    this.body,
    this.revision, {
    this.cloud,
    this.enabled = false,
    this.pending = false,
    this.conflicted = false,
  });
}

class WorkoutNoteChanged extends WorkoutValidation {
  const WorkoutNoteChanged()
    : super(
        'The saved note changed. Review the latest note before saving again.',
      );
}

String? validateWorkoutNote(String input) {
  final body = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  require(
    !body.runes.any(
      (value) =>
          (value < 32 && value != 9 && value != 10) ||
          value == 127 ||
          (value >= 0xd800 && value <= 0xdfff),
    ),
    'Use plain text without control characters.',
  );
  require(
    body.runes.length <= workoutNoteLimit,
    'Use at most $workoutNoteLimit characters.',
  );
  return body.trim().isEmpty ? null : body;
}

extension WorkoutNotesRepository on WorkoutRepository {
  Future<WorkoutNote> readWorkoutNote(String sessionId) =>
      db.transaction(() async {
        await _guard();
        return _readWorkoutNote(sessionId);
      });

  Future<void> saveWorkoutNote(
    String sessionId,
    String input,
    int reviewedRevision, {
    bool sync = false,
  }) async {
    final queued = await db.transaction(() async {
      await _guard();
      final current = await _readWorkoutNote(sessionId);
      if (current.revision != reviewedRevision) {
        throw const WorkoutNoteChanged();
      }
      final body = validateWorkoutNote(input);
      final enabled = sync || current.enabled;
      if (current.body == body && !sync) return false;
      final revision = current.revision + 1;
      await _writeWorkoutNote(sessionId, body, revision);
      if (!enabled) return false;
      await db.customStatement(
        'INSERT INTO workout_note_sync(session_id,enabled) VALUES(?,1) '
        'ON CONFLICT(session_id) DO UPDATE SET enabled=1',
        [sessionId],
      );
      if (!current.pending && (!current.conflicted || sync)) {
        if (current.cloud case final cloud?) {
          await _queueWorkoutNote(sessionId, body, revision, cloud);
        }
      }
      return true;
    });
    if (queued && !_commits.isClosed) _commits.add(null);
  }

  Future<void> useAccountWorkoutNote(String sessionId, int revision) async {
    await db.transaction(() async {
      await _guard();
      final current = await _readWorkoutNote(sessionId);
      if (current.revision != revision) throw const WorkoutNoteChanged();
      final cloud = current.cloud;
      require(
        cloud != null &&
            (current.conflicted || !current.enabled) &&
            !current.pending,
        'The account note is unavailable for review.',
      );
      await _writeWorkoutNote(
        sessionId,
        cloud!['body'] as String?,
        revision + 1,
      );
      await db.customStatement(
        'UPDATE workout_note_sync SET enabled=1,conflicted=0 WHERE session_id=?',
        [sessionId],
      );
    });
  }

  Future<void> _writeWorkoutNote(String id, String? body, int revision) =>
      db.customStatement(
        'INSERT INTO workout_notes(session_id,revision,body) VALUES(?,?,?) '
        'ON CONFLICT(session_id) DO UPDATE SET revision=excluded.revision,body=excluded.body',
        [id, revision, body],
      );

  Future<void> _queueWorkoutNote(
    String id,
    String? body,
    int revision,
    Json cloud,
  ) => db.customStatement(
    'UPDATE workout_note_sync SET pending_body=?,pending_revision=?,conflicted=0 '
    'WHERE session_id=?',
    [
      canonicalJson({
        'body': body,
        'expected_generation': cloud['generation'],
        'expected_revision': cloud['revision'],
        'mutation_id': newId(),
      }),
      revision,
      id,
    ],
  );

  Future<List<String>> pendingWorkoutNoteIds() => db.transaction(() async {
    await _guard();
    final rows = await db
        .customSelect(
          'SELECT session_id FROM workout_note_sync JOIN shadows USING(session_id) '
          'WHERE projection IS NOT NULL AND enabled=1 AND conflicted=0 AND (pending_body IS NOT NULL OR cloud IS NULL) '
          'ORDER BY session_id LIMIT 20',
        )
        .get();
    return rows.map((row) => row.read<String>('session_id')).toList();
  });

  Future<bool> workoutNoteHasCloudAnchor(String id) => db.transaction(() async {
    await _guard();
    return await db
            .customSelect(
              'SELECT revision FROM shadows WHERE session_id=? AND projection IS NOT NULL',
              variables: [Variable(id)],
            )
            .getSingleOrNull() !=
        null;
  });

  Future<String?> pendingWorkoutNoteBody(String id) => db.transaction(() async {
    await _guard();
    final row = await db
        .customSelect(
          'SELECT pending_body FROM workout_note_sync WHERE session_id=?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    return row?.readNullable<String>('pending_body');
  });

  Future<bool> installWorkoutNote(
    String id,
    String generation,
    Json cloud, {
    String? frozen,
    String? result,
  }) => db.transaction(() async {
    await _guard();
    if (cloud['owner_id'] != ownerId || cloud['session_id'] != id) {
      throw const ContractViolation('wrong_owner');
    }
    if (cloud['generation'] != generation) {
      throw const ContractViolation('bootstrap_required');
    }
    final current = await _readWorkoutNote(id);
    final serverBody = cloud['body'] as String?;
    final previous = current.cloud;
    if (frozen == null &&
        (current.pending ||
            previous?['generation'] == generation &&
                (previous!['revision'] as int) > (cloud['revision'] as int))) {
      return false;
    }
    if (frozen == null &&
        previous != null &&
        canonicalJson(previous) == canonicalJson(cloud)) {
      return false;
    }
    if (frozen != null) {
      final pending = await db
          .customSelect(
            'SELECT pending_body,pending_revision FROM workout_note_sync WHERE session_id=?',
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (pending?.readNullable<String>('pending_body') != frozen) return false;
      final requested = jsonDecode(frozen) as Json;
      if (result != 'conflict' &&
          (cloud['body'] != requested['body'] ||
              cloud['generation'] != requested['expected_generation'] ||
              cloud['revision'] !=
                  (requested['expected_revision'] as int) + 1)) {
        throw const ContractViolation();
      }
      final changedAfterSend =
          pending!.read<int>('pending_revision') != current.revision;
      await _storeWorkoutNoteCloud(
        id,
        cloud,
        enabled: true,
        conflicted: result == 'conflict',
      );
      if (result == 'conflict') {
        await _writeWorkoutNote(id, current.body, current.revision + 1);
      } else if (changedAfterSend && serverBody != current.body) {
        await _queueWorkoutNote(id, current.body, current.revision, cloud);
      }
      return true;
    }

    final firstApproval = current.enabled && previous == null;
    final restoredGeneration =
        previous != null && previous['generation'] != cloud['generation'];
    final differingBranches = serverBody != current.body;
    final conflict =
        current.conflicted ||
        current.enabled &&
            differingBranches &&
            (restoredGeneration || firstApproval && cloud['revision'] != 0);
    final preserveLocal = !current.enabled && current.revision != 0 || conflict;
    final body = preserveLocal || firstApproval ? current.body : serverBody;
    final enabled =
        current.enabled || current.revision == 0 && cloud['revision'] != 0;
    await _storeWorkoutNoteCloud(
      id,
      cloud,
      enabled: enabled,
      conflicted: conflict,
    );
    if (current.revision != 0 || body != null) {
      await _writeWorkoutNote(id, body, current.revision + 1);
    }
    if (firstApproval && !conflict && body != serverBody) {
      await _queueWorkoutNote(id, body, current.revision + 1, cloud);
    }
    return true;
  });

  Future<void> _storeWorkoutNoteCloud(
    String id,
    Json cloud, {
    required bool enabled,
    required bool conflicted,
  }) => db.customStatement(
    'INSERT INTO workout_note_sync(session_id,cloud,enabled,conflicted) VALUES(?,?,?,?) '
    'ON CONFLICT(session_id) DO UPDATE SET cloud=excluded.cloud,enabled=excluded.enabled,'
    'conflicted=excluded.conflicted,pending_body=NULL,pending_revision=NULL',
    [id, canonicalJson(cloud), enabled ? 1 : 0, conflicted ? 1 : 0],
  );

  Future<WorkoutNote> _readWorkoutNote(String sessionId) async {
    final row = await db
        .customSelect(
          'SELECT body, revision, cloud, enabled, pending_body, conflicted FROM sessions '
          'LEFT JOIN workout_notes ON workout_notes.session_id=sessions.id '
          'LEFT JOIN workout_note_sync ON workout_note_sync.session_id=sessions.id '
          'WHERE sessions.id=?',
          variables: [Variable(sessionId)],
        )
        .getSingleOrNull();
    require(row != null, 'This workout is no longer available.');
    final cloud = row!.readNullable<String>('cloud');
    return WorkoutNote(
      row.readNullable<String>('body'),
      row.readNullable<int>('revision') ?? 0,
      cloud: cloud == null ? null : jsonDecode(cloud) as Json,
      enabled: row.readNullable<int>('enabled') == 1,
      pending: row.readNullable<String>('pending_body') != null,
      conflicted: row.readNullable<int>('conflicted') == 1,
    );
  }
}
