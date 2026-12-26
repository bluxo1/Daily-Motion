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

extension WorkoutResolutionRepository on WorkoutRepository {
  Future<QueryRow?> _latestWorkoutResolution(String id) => db
      .customSelect(
        'SELECT * FROM workout_resolutions WHERE session_id=? ORDER BY rowid DESC LIMIT 1',
        variables: [Variable(id)],
      )
      .getSingleOrNull();

  Future<void> queueKeepLocal(WorkoutConflictReview reviewed) =>
      _queueWorkoutResolution(reviewed, keepRemote: false);

  Future<void> queueConfirmedKeepRemote(WorkoutConflictReview reviewed) =>
      _queueWorkoutResolution(reviewed, keepRemote: true);

  Future<void> _queueWorkoutResolution(
    WorkoutConflictReview reviewed, {
    required bool keepRemote,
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
          canonicalJson(current.local) != canonicalJson(reviewed.local)) {
        throw const WorkoutValidation(
          'The workout changed. Review the latest versions before resolving this conflict.',
        );
      }
      if (current.resolutionPending) return;
      final local = Map<String, dynamic>.of(current.local)
        ..remove('local_seq')
        ..remove('conflict');
      final mutation = newId();
      final request = <String, dynamic>{
        'command': keepRemote ? 'keep_remote' : 'keep_local',
        'mutation_id': mutation,
        'expected_generation': current.generation,
        'expected_revision': current.cloudRevision,
        if (keepRemote) ...{
          'aggregate_id': id,
          'confirmed': true,
        } else
          'local': local,
      };
      validateTransport(
        keepRemote ? 'KeepRemoteResolution' : 'KeepLocalResolution',
        request,
      );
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
    validateTransport('AcceptedResult', result);
    final revision = result['accepted_revision'] as int;
    if (revision != expected + 1) throw const ContractViolation();
    final current = await workoutConflictReview(id);
    if (current == null ||
        current.generation != request['expected_generation'] ||
        current.local['local_seq'] != row.read<int>('local_seq') ||
        (current.cloudRevision ?? 0) > revision ||
        (keepRemote &&
            (current.cloud == null ||
                (current.cloudRevision != expected &&
                    current.cloudRevision != revision)))) {
      await _failWorkoutResolution(mutation, 'resolution_superseded');
      return true;
    }
    // Materialize the same defaults as a peer installing the server snapshot.
    // The frozen request remains byte-identical for receipt replay.
    final resolved = contractDefaults(
      {
        ...(keepRemote ? current.cloud! : request['local'] as Json),
        'revision': revision,
      },
      transportSchemas['RootProjection'] as Json,
      transportSchemas,
    ) as Json;
    // OpenAPI omits this nullable default, while the resolved snapshot includes it.
    for (final item in allSets(resolved)) {
      final observation = item['observation'] as Json?;
      observation?.putIfAbsent('correction_reason', () => null);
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
    final Object archive = keepRemote
        ? {
            'outbox': archived,
            'workout': current.local,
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
        : archived;
    await db.customStatement(
      "UPDATE workout_resolutions SET state='accepted',archived_outbox=? WHERE mutation_id=?",
      [canonicalJson(archive), mutation],
    );
    await db.customStatement(
      "DELETE FROM outbox WHERE session_id=? AND state!='acknowledged'",
      [id],
    );
    await db.customStatement(
      'INSERT INTO shadows(session_id,revision,projection) VALUES(?,?,?) '
      'ON CONFLICT(session_id) DO UPDATE SET revision=excluded.revision,'
      'projection=excluded.projection,recovery_context=NULL',
      [id, revision, canonicalJson(resolved)],
    );
    if (keepRemote) {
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
