part of 'workout_repository.dart';

typedef WorkoutConflictReview = ({
  Json local,
  Json? cloud,
  int? cloudRevision,
  String? generation,
  bool resolutionPending,
  String? resolutionCommand,
  String? resolutionError,
});

extension WorkoutResolutionReview on WorkoutConflictReview {
  bool get hasStructuralDifference =>
      cloud != null && _workoutStructure(local) != _workoutStructure(cloud!);
}

String _workoutStructure(Json workout) {
  final normalized = contractDefaults(
    workout,
    transportSchemas[workoutHasMeasuredTargets(workout)
            ? 'RootProjection8'
            : workoutHasMeasurements(workout)
            ? 'RootProjection6'
            : 'RootProjection5']
        as Json,
    transportSchemas,
  ) as Json;
  return canonicalJson({
    'supersets': workoutSupersets(workout),
    'exercises': [
      for (final exercise in (normalized['exercises'] as List).cast<Json>())
        {
          for (final entry in exercise.entries)
            if (entry.key != 'sets' && entry.value != null)
              entry.key: entry.value,
          'sets': [
            for (final item in (exercise['sets'] as List).cast<Json>())
              {
                ...item,
                'planned': {
                  for (final entry in (item['planned'] as Json).entries)
                    if (entry.value != null) entry.key: entry.value,
                },
              }..remove('observation'),
          ],
        },
    ],
  });
}

enum WorkoutResolutionChoice {
  keepLocal('keep_local', 'KeepLocalResolution'),
  keepLocalWithBackup('keep_local_with_backup', 'ReplaceWorkoutStructure'),
  keepRemote('keep_remote', 'KeepRemoteResolution'),
  saveBoth('save_both', 'SaveBothResolution');

  const WorkoutResolutionChoice(this.command, this.schema);
  final String command;
  final String schema;
}

extension WorkoutResolutionRepository on WorkoutRepository {
  Future<QueryRow?> _latestWorkoutResolution(String id) => db
      .customSelect(
        'SELECT * FROM workout_resolutions WHERE session_id=? ORDER BY rowid DESC LIMIT 1',
        variables: [Variable(id)],
      )
      .getSingleOrNull();

  Future<void> queueKeepLocal(
    WorkoutConflictReview reviewed, {
    bool contract5 = false,
  }) => _queueWorkoutResolution(
    reviewed,
    WorkoutResolutionChoice.keepLocal,
    contract5: contract5,
  );

  Future<void> queueConfirmedStructuralKeepLocal(
    WorkoutConflictReview reviewed,
  ) => _queueWorkoutResolution(
    reviewed,
    WorkoutResolutionChoice.keepLocalWithBackup,
  );

  Future<void> queueConfirmedKeepRemote(WorkoutConflictReview reviewed) =>
      _queueWorkoutResolution(reviewed, WorkoutResolutionChoice.keepRemote);

  Future<void> queueConfirmedSaveBoth(
    WorkoutConflictReview reviewed, {
    bool contract5 = false,
  }) => _queueWorkoutResolution(
    reviewed,
    WorkoutResolutionChoice.saveBoth,
    contract5: contract5,
  );

  Future<void> _queueWorkoutResolution(
    WorkoutConflictReview reviewed,
    WorkoutResolutionChoice choice, {
    bool contract5 = false,
  }) async {
    await db.transaction(() async {
      await _guard();
      await _requireLegacySync();
      final id = reviewed.local['aggregate_id'] as String;
      final current = await workoutConflictReview(id);
      if (current == null ||
          reviewed.cloudRevision == null ||
          reviewed.generation == null ||
          current.cloudRevision != reviewed.cloudRevision ||
          current.generation != reviewed.generation ||
          canonicalJson(current.local) != canonicalJson(reviewed.local) ||
          canonicalJson(current.cloud) != canonicalJson(reviewed.cloud)) {
        throw const WorkoutValidation(
          'The workout changed. Review the latest versions before resolving this conflict.',
        );
      }
      if (current.resolutionPending) return;
      if (choice == WorkoutResolutionChoice.keepLocalWithBackup) {
        require(
          current.hasStructuralDifference,
          'Review the current exercise structure.',
        );
      }
      final local = Map<String, dynamic>.of(current.local)
        ..remove('local_seq')
        ..remove('conflict');
      final mutation = newId();
      final request = <String, dynamic>{
        'command': choice.command,
        'mutation_id': mutation,
        'expected_generation': current.generation,
        'expected_revision': current.cloudRevision,
        if (choice == WorkoutResolutionChoice.keepRemote) ...{
          'aggregate_id': id,
          'confirmed': true,
        } else
          'local': local,
        if (choice == WorkoutResolutionChoice.keepLocalWithBackup)
          'confirmed': true,
        if (choice == WorkoutResolutionChoice.saveBoth ||
            choice == WorkoutResolutionChoice.keepLocalWithBackup)
          'copied_workout_id': newId(),
      };
      final schema = workoutHasMeasuredTargets(local)
          ? switch (choice) {
              WorkoutResolutionChoice.keepLocal => 'KeepLocalResolution8',
              WorkoutResolutionChoice.keepLocalWithBackup =>
                'ReplaceWorkoutStructure8',
              WorkoutResolutionChoice.saveBoth => 'SaveBothResolution8',
              _ => choice.schema,
            }
          : workoutSupersets(local).isNotEmpty
          ? switch (choice) {
              WorkoutResolutionChoice.keepLocal => 'KeepLocalResolution7',
              WorkoutResolutionChoice.keepLocalWithBackup =>
                'ReplaceWorkoutStructure7',
              WorkoutResolutionChoice.saveBoth => 'SaveBothResolution7',
              _ => choice.schema,
            }
          : workoutHasMeasurements(local)
          ? switch (choice) {
              WorkoutResolutionChoice.keepLocal => 'KeepLocalResolution6',
              WorkoutResolutionChoice.keepLocalWithBackup =>
                'ReplaceWorkoutStructure6',
              WorkoutResolutionChoice.saveBoth => 'SaveBothResolution6',
              _ => choice.schema,
            }
          : contract5
          ? switch (choice) {
              WorkoutResolutionChoice.keepLocal => 'KeepLocalResolution5',
              WorkoutResolutionChoice.saveBoth => 'SaveBothResolution5',
              _ => choice.schema,
            }
          : choice.schema;
      validateTransport(schema, request);
      final body = canonicalJson(request);
      require(
        utf8.encode(body).length <= commandByteLimit,
        'This workout is too large to resolve through sync.',
      );
      await db.customStatement(
        "INSERT INTO workout_resolutions(mutation_id,session_id,request_body,local_seq,state) VALUES(?,?,?,?,'pending')",
        [mutation, id, body, current.local['local_seq']],
      );
    });
    _signalCommit(Duration.zero);
  }

  Future<List<String>> pendingWorkoutResolutions() => db.transaction(() async {
    await _guard();
    await _requireLegacySync();
    return [
      for (final row
          in await db
              .customSelect(
                "SELECT request_body FROM workout_resolutions WHERE state='pending' ORDER BY rowid",
              )
              .get())
        row.read<String>('request_body'),
    ];
  });

  /// Returns true for a server acceptance, including an exact replay whose
  /// receipt is older than the shadow already installed on this device.
  Future<bool> acknowledgeWorkoutResolution(
    String body,
    Json result,
  ) => db.transaction(() async {
    await _guard();
    final request = jsonDecode(body) as Json;
    final mutation = request['mutation_id'];
    final keepRemote = request['command'] == 'keep_remote';
    final saveBoth = request['command'] == 'save_both';
    final structural = request['command'] == 'keep_local_with_backup';
    final needsCopy = saveBoth || structural;
    final replaceOriginal = keepRemote || saveBoth;
    final id = _resolutionWorkoutId(request);
    final row = await _latestWorkoutResolution(id);
    if (row == null || row.read<String>('state') != 'pending') return false;
    if (row.read<String>('request_body') != body ||
        result['mutation_id'] != mutation ||
        result['aggregate_id'] != id) {
      throw const ContractViolation();
    }
    final status = result['status'];
    final expected = request['expected_revision'] as int;
    if (status == 'conflict' || status == 'rejected') {
      validateTransport(
        status == 'conflict' ? 'ConflictResult' : 'RejectedResult',
        result,
      );
      if (status == 'conflict' &&
          (result['expected_revision'] != expected ||
              result['current_revision'] == expected)) {
        throw const ContractViolation();
      }
      await _failWorkoutResolution(mutation, result['error']['code']);
      return false;
    }
    validateTransport(
      needsCopy ? 'SaveBothAcceptedResult' : 'AcceptedResult',
      result,
    );
    final revision = result['accepted_revision'] as int;
    final copyId = request['copied_workout_id'] as String?;
    if (revision != (saveBoth ? expected : expected + 1) ||
        (needsCopy &&
            (copyId == null ||
                copyId == id ||
                result['copied_workout_id'] != copyId))) {
      throw const ContractViolation();
    }
    final current = await workoutConflictReview(id);
    if (current == null ||
        current.generation != request['expected_generation'] ||
        current.local['local_seq'] != row.read<int>('local_seq') ||
        (!saveBoth && (current.cloudRevision ?? 0) > revision) ||
        (keepRemote && current.cloudRevision != revision) ||
        (saveBoth && (current.cloudRevision ?? 0) < revision)) {
      await _failWorkoutResolution(mutation, 'resolution_superseded');
      return true;
    }
    if (structural && (current.cloudRevision ?? 0) < revision) {
      throw const ContractViolation('bootstrap_required');
    }
    if (structural &&
        _workoutStructure(current.cloud!) !=
            _workoutStructure(request['local'] as Json)) {
      throw const ContractViolation('invalid_remote_state');
    }
    if (needsCopy) {
      final copy = await db
          .customSelect(
            'SELECT revision FROM shadows WHERE session_id=? AND projection IS NOT NULL',
            variables: [Variable(copyId!)],
          )
          .getSingleOrNull();
      if (copy == null ||
          copy.read<int>('revision') < 1 ||
          await _read(copyId) == null) {
        final retired = await db
            .customSelect(
              'SELECT id FROM retired_ids WHERE id=?',
              variables: [Variable(copyId)],
            )
            .getSingleOrNull();
        if (retired == null) {
          throw const ContractViolation('bootstrap_required');
        }
        await _failWorkoutResolution(mutation, 'resolution_superseded');
        return true;
      }
    }
    // Materialize the same defaults as a peer installing the server snapshot.
    // The frozen request remains byte-identical for receipt replay.
    final authoritative = replaceOriginal || structural
        ? current.cloud!
        : request['local'] as Json;
    final resolved = contractDefaults(
      {
        ...authoritative,
        'revision': saveBoth ? current.cloudRevision : revision,
      },
      transportSchemas[workoutHasMeasuredTargets(authoritative)
              ? 'RootProjection8'
              : workoutHasMeasurements(authoritative)
              ? 'RootProjection6'
              : 'RootProjection5']
          as Json,
      transportSchemas,
    ) as Json;
    if (!replaceOriginal) {
      // Keep local reserializes observations on the server, including this
      // nullable default. Keep remote retains the cloud observation unchanged.
      for (final item in allSets(resolved)) {
        final observation = item['observation'] as Json?;
        observation?.putIfAbsent('correction_reason', () => null);
      }
    }
    final archived = [
      for (final old
          in await db
              .customSelect(
                "SELECT * FROM outbox WHERE session_id=? AND state!='acknowledged' ORDER BY local_seq",
                variables: [Variable(id)],
              )
              .get())
        old.data,
    ];
    final Object archive = replaceOriginal
        ? {
            'outbox': archived,
            'workout': current.local,
            if (saveBoth) 'copied_workout_id': copyId,
            'drafts': [
              for (final draft
                  in await db
                      .customSelect(
                        'SELECT d.* FROM drafts d JOIN workout_sets s ON s.id=d.set_id '
                        'JOIN exercises e ON e.id=s.exercise_id WHERE e.session_id=?',
                        variables: [Variable(id)],
                      )
                      .get())
                draft.data,
            ],
          }
        : structural
        ? {'outbox': archived, 'copied_workout_id': copyId}
        : archived;
    await db.customStatement(
      "UPDATE workout_resolutions SET state='accepted',archived_outbox=? WHERE mutation_id=?",
      [canonicalJson(archive), mutation],
    );
    await db.customStatement(
      "DELETE FROM outbox WHERE session_id=? AND state!='acknowledged'",
      [id],
    );
    if (!saveBoth) {
      await db.customStatement(
        'INSERT INTO shadows(session_id,revision,projection) VALUES(?,?,?) '
        'ON CONFLICT(session_id) DO UPDATE SET revision=excluded.revision,'
        'projection=excluded.projection,recovery_context=NULL',
        [id, revision, canonicalJson(resolved)],
      );
    }
    if (replaceOriginal) {
      // Rebuild children from the reviewed cloud projection. Drafts cascade
      // with the replaced sets and remain recoverable in the resolution archive.
      await db.customStatement('DELETE FROM exercises WHERE session_id=?', [
        id,
      ]);
      await db.customStatement('DELETE FROM rest_timers WHERE session_id=?', [
        id,
      ]);
    }
    await _write(resolved, row.read<int>('local_seq') + 1);
    await db.customStatement(
      "UPDATE sessions SET has_conflict=0,branch_base=NULL,"
      "metadata=json_remove(metadata,'\$._restore_conflict') WHERE id=?",
      [id],
    );
    return true;
  });

  Future<void> rejectWorkoutResolution(String body, String code) =>
      db.transaction(() async {
        await _guard();
        final request = jsonDecode(body) as Json;
        final row = await _latestWorkoutResolution(
          _resolutionWorkoutId(request),
        );
        if (row?.read<String>('state') == 'pending' &&
            row?.read<String>('request_body') == body) {
          await _failWorkoutResolution(request['mutation_id'], code);
        }
      });

  String _resolutionWorkoutId(Json request) =>
      request['command'] == 'keep_remote'
      ? request['aggregate_id'] as String
      : (request['local'] as Json)['aggregate_id'] as String;

  Future<void> _failWorkoutResolution(Object? mutation, String code) =>
      db.customStatement(
        "UPDATE workout_resolutions SET state='failed',error_code=? WHERE mutation_id=?",
        [code, mutation],
      );
}
