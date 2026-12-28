part of 'workout_repository.dart';

const workoutNoteLimit = 1000;

class WorkoutNote {
  final String? body;
  final int revision;

  const WorkoutNote(this.body, this.revision);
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
      (value) => (value < 32 && value != 9 && value != 10) || value == 127,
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
    int reviewedRevision,
  ) => db.transaction(() async {
    await _guard();
    final current = await _readWorkoutNote(sessionId);
    if (current.revision != reviewedRevision) throw const WorkoutNoteChanged();
    final body = validateWorkoutNote(input);
    if (current.body == body) return;
    await db.customStatement(
      'INSERT INTO workout_notes(session_id,revision,body) VALUES(?,?,?) '
      'ON CONFLICT(session_id) DO UPDATE SET revision=excluded.revision,body=excluded.body',
      [sessionId, reviewedRevision + 1, body],
    );
  });

  Future<WorkoutNote> _readWorkoutNote(String sessionId) async {
    final row = await db
        .customSelect(
          'SELECT body, revision FROM sessions '
          'LEFT JOIN workout_notes ON workout_notes.session_id=sessions.id '
          'WHERE sessions.id=?',
          variables: [Variable(sessionId)],
        )
        .getSingleOrNull();
    require(row != null, 'This workout is no longer available.');
    return WorkoutNote(
      row!.readNullable<String>('body'),
      row.readNullable<int>('revision') ?? 0,
    );
  }
}
