import 'dart:convert';
import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/workout.dart';
import '../domain/rest_timer.dart';
import '../domain/routine.dart';
import '../domain/exercise_catalog.dart';
import '../domain/entry_preferences.dart';
import '../sync/contract_validation.dart';
import '../sync/transport_contract.dart';
import '../sync/transport_limits.dart';
import 'database.dart';

part 'privacy_repository.dart';
part 'workout_notes_repository.dart';
part 'sync_repository.dart';
part 'workout_resolution_repository.dart';
part 'recovery_repository.dart';
part 'routine_repository.dart';
part 'routine_deletion_repository.dart';
part 'routine_resolution_repository.dart';
part 'routine_sync_repository.dart';
part 'catalog_repository.dart';
part 'draft_copy_repository.dart';
part 'entry_preferences_repository.dart';
part 'account_preferences_repository.dart';

class ReviewedSetChanged extends WorkoutValidation {
  const ReviewedSetChanged()
    : super('This set changed. Review the latest entry and try again.');
}

class WorkoutRepository {
  final TrainingDatabase db;
  final String ownerId;
  final DateTime Function() now;
  final String Function() newId;
  final RestClock _restClock;
  final _commits = StreamController<void>.broadcast();
  final _draftOperations = <String, Future<void>>{};
  Stream<void> get commits => _commits.stream;
  void dispose() => unawaited(_commits.close());
  void Function(Duration duration)? onLocalCommit;

  void _signalCommit(Duration duration, {bool changed = true}) {
    try {
      onLocalCommit?.call(duration);
    } catch (_) {
      /* Observability cannot undo a durable save. */
    }
    if (changed && !_commits.isClosed) _commits.add(null);
  }

  WorkoutRepository(
    this.db,
    this.ownerId, {
    DateTime Function()? clock,
    String Function()? idFactory,
    RestClock? restClock,
  }) : now = clock ?? DateTime.now,
       _restClock = restClock ?? WallRestClock(clock ?? DateTime.now),
       newId = idFactory ?? const Uuid().v4;

  Future<void> initialize() => db.transaction(() async {
    require(
      Uuid.isValidUUID(fromString: ownerId),
      'A verified owner UUID is required.',
    );
    final identity = await db
        .customSelect('SELECT * FROM local_identity')
        .getSingleOrNull();
    if (identity == null) {
      await db.customStatement(
        'INSERT INTO local_identity(singleton,owner_id,installation_id) VALUES(1,?,?)',
        [ownerId, newId()],
      );
    } else {
      require(
        identity.read<String>('owner_id') == ownerId,
        'This database belongs to another account.',
      );
      require(
        identity.read<int>('locked') == 0,
        'Sign in to this account to unlock its local data.',
      );
    }
    await db.customStatement(
      'INSERT OR IGNORE INTO sync_metadata(singleton) VALUES(1)',
    );
    await db.customStatement(
      'INSERT OR IGNORE INTO recovery_state(singleton,required) VALUES(1,1)',
    );
  });

  Future<void> _guard() async {
    final identity = await db
        .customSelect('SELECT * FROM local_identity')
        .getSingle();
    require(
      identity.read<String>('owner_id') == ownerId &&
          identity.read<int>('locked') == 0,
      'This account is locked.',
    );
    final remote = await db
        .customSelect('SELECT remote_disabled FROM sync_metadata')
        .getSingle();
    require(
      remote.read<int>('remote_disabled') == 0,
      'This account has been disabled remotely.',
    );
  }

  Future<void> signOut() => db.transaction(() async {
    await _guard();
    await db.customStatement(
      'UPDATE local_identity SET locked=1 WHERE singleton=1',
    );
  });

  /// Call only after verifying this exact owner through the identity provider.
  Future<void> unlockVerifiedOwner(String verifiedOwner) =>
      db.transaction(() async {
        final row = await db
            .customSelect('SELECT owner_id FROM local_identity')
            .getSingle();
        require(
          verifiedOwner == ownerId &&
              row.read<String>('owner_id') == verifiedOwner,
          'Identity does not own this database.',
        );
        require(
          !await remoteDisabled(),
          'This account has been disabled remotely.',
        );
        await db.customStatement(
          'UPDATE local_identity SET locked=0 WHERE singleton=1',
        );
      });

  Future<Json?> _read(String id) async {
    final session = await db
        .customSelect(
          'SELECT * FROM sessions WHERE id=?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (session == null) return null;
    final exercises = await db
        .customSelect(
          'SELECT * FROM exercises WHERE session_id=? ORDER BY ordinal',
          variables: [Variable(id)],
        )
        .get();
    final sets = <String, List<QueryRow>>{};
    for (final row in exercises) {
      final exerciseId = row.read<String>('id');
      sets[exerciseId] = await db
          .customSelect(
            'SELECT * FROM workout_sets WHERE exercise_id=? ORDER BY ordinal',
            variables: [Variable(exerciseId)],
          )
          .get();
    }
    return _decodeProjection(session, exercises, sets);
  }

  Json _decodeProjection(
    QueryRow session,
    List<QueryRow> rows,
    Map<String, List<QueryRow>> sets,
  ) {
    final state = jsonDecode(session.read<String>('metadata')) as Json
      ..remove('_restore_conflict');
    final exercises = <Json>[];
    for (final row in rows) {
      final exercise = jsonDecode(row.read<String>('definition')) as Json;
      exercise['sets'] = [
        for (final item in sets[row.read<String>('id')] ?? <QueryRow>[])
          {
            ...jsonDecode(item.read<String>('prescription')) as Json,
            'observation': item.readNullable<String>('observation') == null
                ? null
                : jsonDecode(item.read<String>('observation')),
          },
      ];
      exercises.add(exercise);
    }
    return {
      ...state,
      'exercises': exercises,
      'local_seq': session.read<int>('local_seq'),
      'conflict': session.read<int>('has_conflict') == 1,
    };
  }

  Future<List<Json>> workouts() => db.transaction(() async {
    await _guard();
    // One consistent snapshot with bounded database round trips, not one series
    // of isolate queries per historical session on every set acknowledgement.
    final sessions = await db
        .customSelect('SELECT * FROM sessions ORDER BY rowid DESC')
        .get();
    final exercises = <String, List<QueryRow>>{};
    for (final row
        in await db
            .customSelect('SELECT * FROM exercises ORDER BY ordinal')
            .get()) {
      exercises.putIfAbsent(row.read<String>('session_id'), () => []).add(row);
    }
    final sets = <String, List<QueryRow>>{};
    for (final row
        in await db
            .customSelect('SELECT * FROM workout_sets ORDER BY ordinal')
            .get()) {
      sets.putIfAbsent(row.read<String>('exercise_id'), () => []).add(row);
    }
    return [
      for (final session in sessions)
        _decodeProjection(
          session,
          exercises[session.read<String>('id')] ?? [],
          sets,
        ),
    ];
  });

  Future<Json?> workout(String id) => db.transaction(() async {
    await _guard();
    return _read(id);
  });

  Future<void> _write(Json state, int sequence) async {
    final meta = Map<String, dynamic>.from(state)
      ..remove('exercises')
      ..remove('local_seq')
      ..remove('conflict');
    final id = state['aggregate_id'] as String;
    await db.customStatement(
      "INSERT INTO sessions(id,metadata,local_seq) VALUES(?,?,?) ON CONFLICT(id) DO UPDATE SET metadata=CASE WHEN json_extract(sessions.metadata,'\$._restore_conflict')=1 THEN json_set(excluded.metadata,'\$._restore_conflict',1) ELSE excluded.metadata END,local_seq=excluded.local_seq",
      [id, canonicalJson(meta), sequence],
    );
    final exercises = (state['exercises'] as List).cast<Json>();
    for (var i = 0; i < exercises.length; i++) {
      final exercise = exercises[i];
      final definition = Map<String, dynamic>.from(exercise)..remove('sets');
      await db.customStatement(
        'INSERT INTO exercises(id,session_id,ordinal,definition) VALUES(?,?,?,?) ON CONFLICT(id) DO UPDATE SET definition=excluded.definition,ordinal=excluded.ordinal',
        [exercise['session_exercise_id'], id, i, canonicalJson(definition)],
      );
      final sets = (exercise['sets'] as List).cast<Json>();
      for (var j = 0; j < sets.length; j++) {
        final item = sets[j];
        final plan = Map<String, dynamic>.from(item)..remove('observation');
        await db.customStatement(
          'INSERT INTO workout_sets(id,exercise_id,ordinal,prescription,observation) VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET observation=excluded.observation',
          [
            item['set_id'],
            exercise['session_exercise_id'],
            j,
            canonicalJson(plan),
            item['observation'] == null
                ? null
                : canonicalJson(item['observation']),
          ],
        );
      }
    }
  }

  Future<String> startFoundationWorkout() async {
    final id = newId();
    final exerciseId = newId();
    await commit(id, 'create_session', {
      'name': 'Upper body',
      'timezone': 'Asia/Kolkata',
      'exercises': [
        {
          'session_exercise_id': exerciseId,
          'variant_id': '10000000-0000-4000-8000-000000000005',
          'name': 'Barbell bench press',
          'loading_basis': 'total_external',
          'rep_convention': 'bilateral',
          'side': 'both',
          'sets': [
            for (var i = 0; i < 3; i++)
              {
                'set_id': newId(),
                'set_class': 'working',
                'set_purpose': 'regular',
                'planned': {
                  'reps': 5,
                  'load': {
                    'value': '60',
                    'unit': 'kg',
                    'basis': 'total_external',
                  },
                  'rest_seconds': 120,
                },
              },
          ],
        },
      ],
    });
    return id;
  }

  Future<String> startEmptyWorkout() async {
    final id = newId();
    await _commit(id, 'create_empty_session', {
      'name': 'Empty workout',
      'timezone': 'UTC',
      'exercises': [],
    }, structural: true);
    return id;
  }

  Future<void> editActiveWorkout(
    String id,
    int reviewedSequence,
    String command,
    Json payload,
  ) async {
    require(
      isWorkoutEditCommand(command) && command != 'create_empty_session',
      'Choose an active workout edit.',
    );
    await _commit(
      id,
      command,
      payload,
      structural: true,
      reviewedSequence: reviewedSequence,
    );
  }

  Future<void> discardUnsentEmptyWorkout(
    String id,
    int reviewedSequence,
  ) async {
    await db.transaction(() async {
      await _guard();
      await _requireLegacySync();
      final current = await _read(id);
      require(
        current != null &&
            current['local_seq'] == reviewedSequence &&
            current['status'] == 'active' &&
            current['conflict'] != true &&
            (current['exercises'] as List).isEmpty,
        'The workout changed. Review it again before discarding.',
      );
      final commands = await db
          .customSelect(
            'SELECT operation,state,frozen_body FROM outbox WHERE session_id=?',
            variables: [Variable(id)],
          )
          .get();
      final creation = commands.singleOrNull;
      require(
        creation != null &&
            creation.read<String>('state') == 'pending' &&
            creation.readNullable<String>('frozen_body') == null &&
            (jsonDecode(creation.read<String>('operation'))
                    as Json)['command'] ==
                'create_empty_session',
        'This workout may already be syncing. Abandon it to end it safely.',
      );
      await db.customStatement('DELETE FROM outbox WHERE session_id=?', [id]);
      await db.customStatement('DELETE FROM sessions WHERE id=?', [id]);
    });
    _signalCommit(Duration.zero);
  }

  Future<bool> editWorkoutSupersets(
    String id,
    int reviewedSequence,
    List<Json> groups,
  ) => _commit(id, 'set_supersets', {
    'supersets': groups,
  }, reviewedSequence: reviewedSequence);

  Future<bool> commit(String id, String command, Json payload) =>
      _commit(id, command, payload);

  Future<bool> correctReviewedSet(
    String id,
    Json payload,
    Json reviewedObservation,
  ) => _commit(
    id,
    'correct_set',
    payload,
    reviewedObservation: _observationForComparison(reviewedObservation),
  );

  Future<bool> correctReviewedMeasurement(
    String id,
    Json payload,
    Json reviewedObservation,
  ) => _commit(
    id,
    'correct_measurement',
    payload,
    reviewedObservation: _observationForComparison(reviewedObservation),
  );

  Future<bool> undoReviewedSet(String id, Json exercise, Json item) => _commit(
    id,
    'undo_recorded_set',
    {
      'session_exercise_id': exercise['session_exercise_id'],
      'set_id': item['set_id'],
    },
    reviewedObservation: _observationForComparison(item['observation'] as Json),
  );

  String _observationForComparison(Json observation) => canonicalJson(
    contractDefaults(
      {...observation, 'correction_reason': observation['correction_reason']},
      transportSchemas[observation['actual'] is Json &&
                  !observation['actual'].containsKey('reps')
              ? 'MeasurementObservation'
              : 'Observation']
          as Json,
      transportSchemas,
    ),
  );

  Future<bool> _commit(
    String id,
    String command,
    Json payload, {
    bool notify = true,
    String? reviewedObservation,
    bool structural = false,
    int? reviewedSequence,
  }) async {
    final watch = Stopwatch()..start();
    final timing = isRecordCommand(command) ? await _restClock.sample() : null;
    final result = await db.transaction(() async {
      await _guard();
      if (structural ||
          isMeasurementCommand(command) ||
          isMeasuredRoutineStart(command) ||
          isV7WorkoutCommand(command)) {
        await _requireLegacySync();
      }
      require(
        structural == isWorkoutEditCommand(command),
        'Use a compatible workout editor.',
      );
      require(
        command != 'delete_session',
        'Permanent local erasure is not enabled in the foundation build.',
      );
      require(
        await db
                .customSelect(
                  'SELECT id FROM retired_ids WHERE id=?',
                  variables: [Variable(id)],
                )
                .getSingleOrNull() ==
            null,
        'This ID has been permanently retired.',
      );
      if ((await _latestWorkoutResolution(id))?.read<String>('state') ==
          'pending') {
        throw const WorkoutValidation(
          'This workout is waiting for a resolution to sync. Your edits can be saved after it finishes.',
        );
      }
      final previous = await _read(id);
      if (reviewedSequence != null) {
        require(
          previous != null &&
              previous['local_seq'] == reviewedSequence &&
              previous['status'] == 'active' &&
              previous['conflict'] != true,
          'The workout changed. Review the latest exercises before editing.',
        );
      }
      require(
        command != 'undo_recorded_set' || reviewedObservation != null,
        'Review the recorded set before undoing it.',
      );
      if (reviewedObservation != null) {
        final current = previous == null
            ? null
            : allSets(previous)
                      .where((set) => set['set_id'] == payload['set_id'])
                      .firstOrNull?['observation']
                  as Json?;
        if (current == null ||
            _observationForComparison(current) != reviewedObservation) {
          throw const ReviewedSetChanged();
        }
      }
      final creating = isWorkoutCreation(command);
      final newExercises = creating
          ? (payload['exercises'] as List).cast<Json>()
          : (command == 'add_exercise' ||
                command == 'substitute_exercise' ||
                command == 'add_measured_exercise' ||
                command == 'substitute_measured_exercise')
          ? [payload['exercise'] as Json]
          : const <Json>[];
      if (creating || newExercises.isNotEmpty || command == 'add_set') {
        final ids = <String>[
          if (creating) id,
          if (command == 'add_set') payload['set']['set_id'] as String,
          for (final exercise in newExercises) ...[
            exercise['session_exercise_id'] as String,
            for (final item in exercise['sets'] as List)
              item['set_id'] as String,
          ],
        ];
        if (structural ||
            isV7WorkoutCommand(command) ||
            isMeasuredRoutineStart(command)) {
          await _guardWorkoutRoutineIdentities(ids);
        }
        for (final child in ids) {
          final used = await db
              .customSelect(
                'SELECT id FROM sessions WHERE id=? UNION ALL SELECT id FROM exercises WHERE id=? UNION ALL SELECT id FROM workout_sets WHERE id=? UNION ALL SELECT id FROM retired_ids WHERE id=?',
                variables: [
                  Variable(child),
                  Variable(child),
                  Variable(child),
                  Variable(child),
                ],
              )
              .get();
          require(
            used.isEmpty,
            'This workout or child ID is already used or retired.',
          );
        }
      }
      if (creating) {
        for (final row
            in await db.customSelect('SELECT metadata FROM sessions').get()) {
          require(
            (jsonDecode(row.read<String>('metadata')) as Json)['status'] !=
                'active',
            'Resume or finish the active workout first.',
          );
        }
      }
      if (isRecordCommand(command) &&
          previous != null &&
          allSets(previous).any(
            (s) => s['set_id'] == payload['set_id'] && s['observation'] != null,
          )) {
        return false;
      }
      final identity = await db
          .customSelect('SELECT installation_id FROM local_identity')
          .getSingle();
      final shadow = await db
          .customSelect(
            'SELECT revision,recovery_context FROM shadows WHERE session_id=?',
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      final head = await db
          .customSelect(
            "SELECT * FROM outbox WHERE session_id=? AND state != 'acknowledged' ORDER BY local_seq DESC LIMIT 1",
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      final stamp = now().toUtc().toIso8601String();
      final branchRow = await db
          .customSelect(
            'SELECT branch_base FROM sessions WHERE id=?',
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      final branchBase =
          branchRow?.readNullable<int>('branch_base') ??
          shadow?.read<int>('revision') ??
          0;
      final operation = <String, dynamic>{
        'mutation_id': newId(),
        'installation_id': identity.read<String>('installation_id'),
        'aggregate_type': 'workout_session',
        'aggregate_id': id,
        'expected_revision': branchBase,
        'command': command,
        'occurred_at': stamp,
        'recorded_at': stamp,
        'payload': copyJson(payload),
      };
      final recoveryRequired = await _recoveryRequired();
      Json? origin;
      if (recoveryRequired) {
        try {
          origin = await _captureOrigin(
            head,
            shadow,
            newRoot: previous == null,
          );
        } on ContractViolation {
          // Unverifiable cloud provenance cannot block an otherwise valid local
          // save. Retain its predecessor and quarantine this new unknown origin.
          origin = null;
        }
      }
      if (origin != null) operation.addAll({'schema_version': 2, ...origin});
      // Reserve enough room for the largest supported integer revision before accepting locally.
      final bounded = {...operation, 'expected_revision': 9223372036854775807};
      require(
        utf8.encode(canonicalJson(bounded)).length <= commandByteLimit,
        'This edit exceeds the command size limit. Your draft is retained.',
      );
      final domainOperation = _withoutRecoveryFields(operation);
      // A dependent offline edit can originate at revision zero. Its wire
      // revision is assigned only after its predecessor receives a receipt.
      final validationOperation =
          (structural ||
                  isMeasurementCommand(command) ||
                  isV7WorkoutCommand(command)) &&
              !creating &&
              branchBase == 0
          ? {...domainOperation, 'expected_revision': 1}
          : domainOperation;
      validateEnvelope(validationOperation);
      try {
        if (isMeasuredRoutineStart(command)) {
          validateTransport(
            'CreateMeasuredSessionOperation',
            validationOperation,
          );
        } else if (isV7WorkoutCommand(command)) {
          validateTransport('SupersetWorkoutOperation', validationOperation);
        } else if (isMeasurementCommand(command)) {
          validateTransport('MeasuredWorkoutOperation', validationOperation);
        } else if (structural) {
          validateTransport('EditWorkoutOperation', validationOperation);
        } else {
          validateTransport(
            origin == null ? 'Operation' : 'OperationV2',
            operation,
          );
        }
      } on ContractViolation {
        throw const WorkoutValidation(
          'This edit does not match the supported workout contract. Your draft is retained.',
        );
      }
      final next = applyOperation(previous, domainOperation)!;
      final sequence = (previous?['local_seq'] as int? ?? 0) + 1;
      await _write(next, sequence);
      await db.customStatement('UPDATE sessions SET branch_base=? WHERE id=?', [
        branchBase,
        id,
      ]);
      await db.customStatement(
        'INSERT INTO outbox(mutation_id,session_id,local_seq,predecessor_id,origin_base,operation,state,wire_version,origin_context) VALUES(?,?,?,?,?,?,?,?,?)',
        [
          operation['mutation_id'],
          id,
          sequence,
          head?.read<String>('mutation_id'),
          branchBase,
          canonicalJson(operation),
          'pending',
          recoveryRequired ? 2 : 1,
          origin == null ? null : canonicalJson(origin),
        ],
      );
      if (isObservationCommand(command) || command == 'undo_recorded_set') {
        await db.customStatement(
          'INSERT INTO local_observations(session_id,local_seq,set_id,payload) VALUES(?,?,?,?)',
          [
            id,
            sequence,
            payload['set_id'],
            canonicalJson({
              ...payload,
              if (command == 'undo_recorded_set') 'command': command,
              'occurred_at': stamp,
              'recorded_at': stamp,
            }),
          ],
        );
        await db.customStatement('DELETE FROM drafts WHERE set_id=?', [
          payload['set_id'],
        ]);
        if (isRecordCommand(command) &&
            payload['execution_status'] != 'skipped') {
          final rest = restAfterRecord(next, payload);
          if (rest == null) {
            await db.customStatement(
              'DELETE FROM rest_timers WHERE session_id=?',
              [id],
            );
          } else {
            await db.customStatement(
              'INSERT INTO rest_timers(session_id,anchor,deadline,monotonic_us,continuity_id,uncertain) VALUES(?,?,?,?,?,?) ON CONFLICT(session_id) DO UPDATE SET anchor=excluded.anchor,deadline=excluded.deadline,monotonic_us=excluded.monotonic_us,continuity_id=excluded.continuity_id,uncertain=excluded.uncertain',
              [
                id,
                timing!.wall.toUtc().toIso8601String(),
                timing.wall
                    .toUtc()
                    .add(Duration(seconds: rest))
                    .toIso8601String(),
                timing.elapsedUs,
                timing.continuityId,
                timing.elapsedUs == null || timing.continuityId == null ? 1 : 0,
              ],
            );
          }
        }
      }
      if (command == 'complete_session' ||
          command == 'abandon_session' ||
          (command == 'undo_recorded_set' &&
              allSets(previous!)
                      .where(isAttemptedSet)
                      .fold<Json?>(
                        null,
                        (latest, set) =>
                            latest == null ||
                                set['observation']['completion_seq'] >
                                    latest['observation']['completion_seq']
                            ? set
                            : latest,
                      )?['set_id'] ==
                  payload['set_id'])) {
        await db.customStatement('DELETE FROM rest_timers WHERE session_id=?', [
          id,
        ]);
      }
      return true;
    });
    watch.stop();
    if (notify) _signalCommit(watch.elapsed, changed: result);
    return result;
  }

  // The same owner repository outlives the editors for this set. Queue before
  // opening a transaction so a reopened editor reads after the previous edits.
  Future<T> _draftTransaction<T>(String setId, Future<T> Function() action) {
    final result = (_draftOperations[setId] ?? Future<void>.value()).then(
      (_) => db.transaction(() async {
        await _guard();
        return action();
      }),
    );
    late final Future<void> tail;
    void release() {
      if (identical(_draftOperations[setId], tail)) {
        _draftOperations.remove(setId);
      }
    }

    tail = result.then<void>(
      (_) => release(),
      onError: (Object _, StackTrace _) => release(),
    );
    _draftOperations[setId] = tail;
    return result;
  }

  Future<void> saveDraft(String setId, Json values) async {
    final encoded = canonicalJson(values);
    return _draftTransaction(setId, () async {
      final item = await db
          .customSelect(
            'SELECT observation FROM workout_sets WHERE id=?',
            variables: [Variable(setId)],
          )
          .getSingle();
      if (item.readNullable<String>('observation') != null) return;
      await db.customStatement(
        'INSERT INTO drafts(set_id,values_json) VALUES(?,?) ON CONFLICT(set_id) DO UPDATE SET values_json=excluded.values_json',
        [setId, encoded],
      );
    });
  }

  Future<Json?> draft(String setId) =>
      _draftTransaction(setId, () => _readDraft(setId));

  Future<Json?> _readDraft(String setId) async {
    final row = await db
        .customSelect(
          'SELECT values_json FROM drafts WHERE set_id=?',
          variables: [Variable(setId)],
        )
        .getSingleOrNull();
    return row == null
        ? null
        : jsonDecode(row.read<String>('values_json')) as Json;
  }

  Future<DateTime?> timerDeadline(String sessionId) => db.transaction(() async {
    await _guard();
    final row = await db
        .customSelect(
          'SELECT deadline FROM rest_timers WHERE session_id=?',
          variables: [Variable(sessionId)],
        )
        .getSingleOrNull();
    return row == null ? null : DateTime.parse(row.read<String>('deadline'));
  });

  Future<QueryRow?> _restTimer(String sessionId) => db
      .customSelect(
        "SELECT rest_timers.*, sessions.local_seq FROM rest_timers JOIN sessions ON sessions.id=rest_timers.session_id WHERE session_id=? AND json_extract(sessions.metadata,'\$.status')='active'",
        variables: [Variable(sessionId)],
      )
      .getSingleOrNull();

  RestTimerRevision _restRevision(QueryRow row) => (
    sessionId: row.read<String>('session_id'),
    workoutSequence: row.read<int>('local_seq'),
    anchor: row.read<String>('anchor'),
    deadline: row.read<String>('deadline'),
  );

  RestAnchor _restAnchor(QueryRow row) => RestAnchor(
    DateTime.parse(row.read<String>('anchor')),
    DateTime.parse(row.read<String>('deadline')),
    elapsedUs: row.readNullable<int>('monotonic_us'),
    continuityId: row.readNullable<String>('continuity_id'),
    uncertain: row.read<int>('uncertain') == 1,
  );

  Future<RestDisplay?> restDisplay(String sessionId) async {
    final sample = await _restClock.sample();
    return db.transaction(() async {
      await _guard();
      final row = await _restTimer(sessionId);
      if (row == null) return null;
      final display = _restAnchor(row)
          .project(sample, revision: _restRevision(row));
      if (display.uncertain && row.read<int>('uncertain') == 0) {
        await db.customStatement(
          'UPDATE rest_timers SET uncertain=1 WHERE session_id=?',
          [sessionId],
        );
      }
      return display;
    });
  }

  Future<RestDisplay?> adjustTimer(
    RestTimerRevision expected,
    Duration change,
  ) async {
    final sample = await _restClock.sample();
    return db.transaction(() async {
      await _guard();
      final row = await _restTimer(expected.sessionId);
      if (row == null) return null;
      final current = _restRevision(row);
      final anchor = _restAnchor(row);
      // A stale adjustment can refresh the display but cannot change new rest.
      if (current != expected) return anchor.project(sample, revision: current);

      final adjusted = anchor.adjust(sample, change);
      final revision = (
        sessionId: current.sessionId,
        workoutSequence: current.workoutSequence,
        anchor: adjusted.wall.toIso8601String(),
        deadline: adjusted.deadline.toIso8601String(),
      );
      await db.customStatement(
        'UPDATE rest_timers SET anchor=?,deadline=?,monotonic_us=?,continuity_id=?,uncertain=? WHERE session_id=?',
        [
          revision.anchor,
          revision.deadline,
          adjusted.elapsedUs,
          adjusted.continuityId,
          adjusted.uncertain ? 1 : 0,
          revision.sessionId,
        ],
      );
      return adjusted.project(sample, revision: revision);
    });
  }

  Future<bool> cancelTimer(RestTimerRevision expected) =>
      db.transaction(() async {
        await _guard();
        final row = await _restTimer(expected.sessionId);
        if (row == null) return true;
        if (_restRevision(row) != expected) return false;
        await db.customStatement('DELETE FROM rest_timers WHERE session_id=?', [
          expected.sessionId,
        ]);
        return true;
      });

  Future<int> pendingCount() => db.transaction(() async {
    await _guard();
    return (await db
            .customSelect(
              "SELECT count(*) AS count FROM outbox WHERE state != 'acknowledged' AND last_error IS NOT 'retired_id'",
            )
            .getSingle())
        .read<int>('count');
  });

  /// Freezing precedes HTTP. A dependent uses its own predecessor receipt, even after newer pulls.
  Future<String?> prepareHead(
    String id, {
    bool structural = true,
    bool measurement = true,
    bool supersets = false,
    bool measuredTargets = false,
  }) => db.transaction(() async {
    await _guard();
    final resolution = await _latestWorkoutResolution(id);
    if (resolution != null && resolution.read<String>('state') != 'accepted') {
      return null;
    }
    // The local-only marker survives further logging, including on a phone
    // that originally downloaded this root and has no historical outbox rows.
    final session = await db
        .customSelect(
          "SELECT s.has_conflict,json_extract(s.metadata,'\$._restore_conflict') AS restore_conflict,"
          'h.revision AS cloud_revision FROM sessions s '
          'LEFT JOIN shadows h ON h.session_id=s.id WHERE s.id=?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (session?.readNullable<int>('restore_conflict') == 1) return null;
    final row = await db
        .customSelect(
          "SELECT * FROM outbox WHERE session_id=? AND state != 'acknowledged' ORDER BY local_seq LIMIT 1",
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (row == null || row.read<String>('state') != 'pending') return null;
    final op = jsonDecode(row.read<String>('operation')) as Json;
    if (!structural && isWorkoutEditCommand(op['command'])) return null;
    if (!measurement && isMeasurementCommand(op['command'])) return null;
    if (!supersets && isV7WorkoutCommand(op['command'])) return null;
    if (!measuredTargets && isMeasuredRoutineStart(op['command'])) return null;
    if (await _recoveryRequired() && !await _eligibleRecoveryHead(row)) {
      return null;
    }
    if (row.readNullable<String>('frozen_body') != null) {
      return row.read<String>('frozen_body');
    }
    var revision = row.read<int>('origin_base');
    final predecessor = row.readNullable<String>('predecessor_id');
    if (predecessor != null) {
      final receipt = await db
          .customSelect(
            'SELECT accepted_revision,accepted_context FROM outbox WHERE mutation_id=?',
            variables: [Variable(predecessor)],
          )
          .getSingle();
      if (receipt.readNullable<int>('accepted_revision') == null) return null;
      if (await _recoveryRequired()) {
        final encoded = receipt.readNullable<String>('accepted_context');
        if (encoded == null) return null;
        final accepted = RecoveryContext._decode(encoded);
        if (accepted.ownerId != ownerId) {
          throw const ContractViolation('wrong_owner');
        }
        if (canonicalJson(accepted.origin) !=
            row.readNullable<String>('origin_context')) {
          return null;
        }
      }
      revision = receipt.read<int>('accepted_revision');
    }
    final cloudRevision = session?.readNullable<int>('cloud_revision');
    // This head has never been frozen or sent. Its known-stale base cannot
    // succeed, but an already-frozen head must retain its exact replay path.
    if (session?.read<int>('has_conflict') == 1 &&
        cloudRevision != null &&
        cloudRevision > revision) {
      await db.customStatement(
        "UPDATE outbox SET state='conflict',last_error='revision_conflict' WHERE mutation_id=?",
        [row.read<String>('mutation_id')],
      );
      return null;
    }
    op['expected_revision'] = revision;
    final frozen = canonicalJson(op);
    await db.customStatement(
      'UPDATE outbox SET frozen_body=? WHERE mutation_id=?',
      [frozen, row.read<String>('mutation_id')],
    );
    return frozen;
  });

  Future<void> acknowledge(Json result) => db.transaction(() async {
    await _guard();
    await _installAck(result);
  });

  Future<void> installRemote(Json projection) => db.transaction(() async {
    await _guard();
    await _requireLegacySync();
    await _installRemote(projection);
  });

  Future<void> _installRemote(Json projection) =>
      _installConnectedRemote(projection, external: true);

  /// Validate every page before one activation transaction; retain branches logged during download.
  Future<void> installBootstrap(
    List<Json> pages,
    List<String> checksums,
    String cursor,
  ) async {
    require(
      pages.length == checksums.length && pages.isNotEmpty,
      'Incomplete snapshot.',
    );
    var size = 0;
    for (var i = 0; i < pages.length; i++) {
      final bytes = utf8.encode(canonicalJson(pages[i]));
      require(
        sha256.convert(bytes).toString() == checksums[i],
        'Snapshot checksum mismatch.',
      );
      size += bytes.length;
    }
    require(size <= transportSnapshotLimit, 'Snapshot capacity exceeded.');
    await db.transaction(() async {
      await _guard();
      await _requireLegacySync();
      final seen = <String>{};
      for (final page in pages) {
        for (final raw in page['roots'] as List) {
          final root = raw as Json;
          require(
            seen.add(root['aggregate_id'] as String),
            'Duplicate snapshot root.',
          );
          await _installRemote(root);
        }
      }
      // Missing clean roots disappear; pending roots and their original bases survive.
      for (final row
          in await db.customSelect('SELECT session_id FROM shadows').get()) {
        final id = row.read<String>('session_id');
        if (seen.contains(id)) continue;
        final pending = await db
            .customSelect(
              "SELECT mutation_id FROM outbox WHERE session_id=? AND state != 'acknowledged' LIMIT 1",
              variables: [Variable(id)],
            )
            .getSingleOrNull();
        await db.customStatement('DELETE FROM shadows WHERE session_id=?', [
          id,
        ]);
        if (pending == null) {
          await db.customStatement('DELETE FROM sessions WHERE id=?', [id]);
        }
      }
      await db.customStatement(
        'UPDATE local_identity SET cursor=? WHERE singleton=1',
        [cursor],
      );
    });
  }
}
