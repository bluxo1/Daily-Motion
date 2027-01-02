part of 'workout_repository.dart';

String _syncSchema(String schema, int contract) =>
    contract == 1 ? schema : '$schema$contract';

/// All synchronization installations use the same SQLite connection and short
/// transactions as local commands. No transaction spans a network request.
extension SynchronizationRepository on WorkoutRepository {
  /// Read both versions of a conflicted workout from the same owner snapshot.
  Future<WorkoutConflictReview?> workoutConflictReview(String sessionId) =>
      db.transaction(() async {
        await _guard();
        final local = await _read(sessionId);
        if (local == null || local['conflict'] != true) return null;
        final shadow = await db
            .customSelect(
              'SELECT revision,projection FROM shadows WHERE session_id=?',
              variables: [Variable(sessionId)],
            )
            .getSingleOrNull();
        final encoded = shadow?.readNullable<String>('projection');
        final resolution = await _latestWorkoutResolution(sessionId);
        final generation = (await syncMetadata())['generation'] as String?;
        return (
          local: local,
          generation: generation,
          resolutionPending: resolution?.read<String>('state') == 'pending',
          resolutionCommand: resolution == null
              ? null
              : (jsonDecode(resolution.read<String>('request_body'))
                        as Json)['command']
                    as String,
          resolutionError: resolution?.readNullable<String>('error_code'),
          cloud: encoded == null ? null : jsonDecode(encoded) as Json,
          cloudRevision: encoded == null ? null : shadow!.read<int>('revision'),
        );
      });

  Future<Json> syncMetadata() => db.transaction(() async {
    await _guard();
    final row = await db
        .customSelect('SELECT * FROM sync_metadata')
        .getSingle();
    final identity = await db
        .customSelect('SELECT * FROM local_identity')
        .getSingle();
    return {
      ...row.data,
      'cursor': identity.readNullable<String>('cursor'),
      'installation_id': identity.read<String>('installation_id'),
    };
  });

  Future<List<String>> pendingRoots() => db.transaction(() async {
    await _guard();
    return [
      for (final row
          in await db
              .customSelect(
                "SELECT session_id FROM outbox WHERE state='pending' GROUP BY session_id ORDER BY min(rowid)",
              )
              .get())
        row.read<String>('session_id'),
    ];
  });

  Future<int> attentionCount() => db.transaction(() async {
    await _guard();
    // Historical evidence itself is durable attention. Deriving this from the
    // committed receipt avoids a second flag or a later upload attempt, while
    // leaving the pending command, working branch and acknowledgement untouched.
    return (await db.customSelect(
      '''SELECT (SELECT count(*) FROM sessions WHERE has_conflict=1) +
                (SELECT count(DISTINCT o.session_id) FROM outbox o
                 WHERE o.state='pending' AND
                   (o.last_error IN ('timeline_reconciliation_required','recovery_metadata_unverified')
                    OR EXISTS(SELECT 1 FROM historical_receipts h
                              WHERE h.mutation_id=o.mutation_id))) AS count''',
    ).getSingle()).read<int>('count');
  });

  Future<bool> remoteDisabled() async {
    final identity = await db
        .customSelect('SELECT owner_id FROM local_identity')
        .getSingle();
    if (identity.read<String>('owner_id') != ownerId) {
      throw const ContractViolation('wrong_owner');
    }
    return (await db
                .customSelect('SELECT remote_disabled FROM sync_metadata')
                .getSingle())
            .read<int>('remote_disabled') ==
        1;
  }

  Future<void> markAttempts(List<String> mutations) => db.transaction(() async {
    await _guard();
    for (final id in mutations) {
      final row = await db
          .customSelect(
            'SELECT frozen_body FROM outbox WHERE mutation_id=?',
            variables: [Variable(id)],
          )
          .getSingle();
      final frozen = row.read<String>('frozen_body');
      final operation = jsonDecode(frozen) as Json;
      validateTransport(
        operation['schema_version'] == 2
            ? 'OperationV2'
            : workoutOperationSchema(operation['command']),
        operation,
      );
      validateEnvelope(_withoutRecoveryFields(operation));
      await db.customStatement(
        'UPDATE outbox SET attempt_count=attempt_count+1,request_digest=? WHERE mutation_id=?',
        [sha256.convert(utf8.encode(frozen)).toString(), id],
      );
    }
  });

  Future<void> recordSyncFailure(String code, {DateTime? nextAttempt}) =>
      db.transaction(() async {
        await _guard();
        await db.customStatement(
          'UPDATE sync_metadata SET last_error=?,retry_attempt=retry_attempt+1,next_attempt=?',
          [code, nextAttempt?.toUtc().toIso8601String()],
        );
      });

  Future<void> clearSyncFailure() => db.transaction(() async {
    await _guard();
    await db.customStatement(
      'UPDATE sync_metadata SET last_error=NULL,retry_attempt=0,next_attempt=NULL',
    );
  });

  Future<void> markOversized(String id) => db.transaction(() async {
    await _guard();
    await db.customStatement(
      "UPDATE outbox SET state='rejected',last_error='command_capacity' WHERE mutation_id=?",
      [id],
    );
    await db.customStatement(
      'UPDATE sessions SET has_conflict=1 WHERE id=(SELECT session_id FROM outbox WHERE mutation_id=?)',
      [id],
    );
  });

  void _ownerContext(Json response, {int contract = 1}) {
    if (![1, 3, 5, 6, 7, 8, 9].contains(contract) ||
        response['schema_version'] != contract) {
      throw const ContractViolation('upgrade_required');
    }
    if (response['owner_id'] != ownerId) {
      throw const ContractViolation('wrong_owner');
    }
  }

  Future<void> installAcknowledgements(
    PushResponseDto response,
    List<String> sent,
  ) => _installAcknowledgements(response.json, sent, 1);

  Future<void> installRoutineAcknowledgements(
    PushResponse3Dto response,
    List<String> sent,
  ) => _installAcknowledgements(response.json, sent, 3);

  Future<void> installWorkoutEditAcknowledgements(
    PushResponse5Dto response,
    List<String> sent,
  ) => _installAcknowledgements(response.json, sent, 5);

  Future<void> installMeasuredWorkoutAcknowledgements(
    PushResponse6Dto response,
    List<String> sent,
  ) => _installAcknowledgements(response.json, sent, 6);

  Future<void> installSupersetAcknowledgements(
    PushResponse7Dto response,
    List<String> sent,
  ) => _installAcknowledgements(
    response.json,
    sent,
    response.json['schema_version'] as int,
  );

  Future<void> _installAcknowledgements(
    Json response,
    List<String> sent,
    int contract,
  ) => db.transaction(() async {
    await _guard();
    validateTransport(_syncSchema('PushResponse', contract), response);
    _ownerContext(response, contract: contract);
    final metadata = await syncMetadata();
    if (metadata['generation'] != null &&
        metadata['generation'] != response['generation']) {
      throw const ContractViolation('bootstrap_required');
    }
    if (response['erasure_epoch'] != metadata['erasure_epoch']) {
      throw const ContractViolation('bootstrap_required');
    }
    final results = (response['results'] as List).cast<Json>();
    if (results.length != sent.length ||
        results.map((r) => r['mutation_id']).toSet().length != sent.length ||
        results.any((r) => !sent.contains(r['mutation_id']))) {
      throw const ContractViolation();
    }
    for (final result in results) {
      final deletion = contract == 9
          ? await _routineDeletionMutation(result['mutation_id'] as String)
          : null;
      if (deletion != null) {
        await _installRoutineDeletionResult(deletion, result);
      } else if (contract != 1 &&
          await _isRoutineMutation(result['mutation_id'] as String)) {
        await _installRoutineAck(result);
      } else {
        await _installAck(result, routineAware: contract != 1);
      }
    }
  });

  Future<void> _installAck(Json result, {bool routineAware = false}) async {
    await _requireLegacySync();
    final row = await db
        .customSelect(
          'SELECT * FROM outbox WHERE mutation_id=?',
          variables: [Variable(result['mutation_id'] as String)],
        )
        .getSingleOrNull();
    if (row == null ||
        row.read<String>('session_id') != result['aggregate_id']) {
      throw const ContractViolation();
    }
    final id = row.read<String>('session_id');
    final retired = await db
        .customSelect(
          'SELECT id FROM retired_ids WHERE id=?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    if (retired != null) {
      return; // A historical receipt is not evidence of a live entity.
    }
    final frozen = row.readNullable<String>('frozen_body');
    if (frozen == null) throw const ContractViolation();
    final op = jsonDecode(frozen) as Json;
    if (['accepted', 'duplicate'].contains(result['status'])) {
      final revision = result['accepted_revision'] as int;
      if (revision != op['expected_revision'] + 1) {
        throw const ContractViolation();
      }
      if (row.readNullable<int>('accepted_revision') != null &&
          row.read<int>('accepted_revision') != revision) {
        throw const ContractViolation();
      }
      await db.customStatement(
        "UPDATE outbox SET state='acknowledged',accepted_revision=?,last_error=NULL WHERE mutation_id=?",
        [revision, result['mutation_id']],
      );
      final shadow = await db
          .customSelect(
            'SELECT * FROM shadows WHERE session_id=?',
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (shadow == null || shadow.read<int>('revision') < revision) {
        if ((shadow?.read<int>('revision') ?? 0) != op['expected_revision']) {
          throw const ContractViolation('bootstrap_required');
        }
        final previous = shadow?.readNullable<String>('projection');
        final projection = applyRemoteOperation(
          previous == null ? null : jsonDecode(previous) as Json,
          op,
          transportSchemas,
          revision: revision,
        );
        await db.customStatement(
          'INSERT INTO shadows(session_id,revision,projection) VALUES(?,?,?) ON CONFLICT(session_id) DO UPDATE SET revision=excluded.revision,projection=excluded.projection',
          [id, revision, projection == null ? null : canonicalJson(projection)],
        );
      }
      final pending = await db
          .customSelect(
            "SELECT mutation_id FROM outbox WHERE session_id=? AND state!='acknowledged' LIMIT 1",
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (pending == null) {
        final latest = await db
            .customSelect(
              'SELECT revision FROM shadows WHERE session_id=?',
              variables: [Variable(id)],
            )
            .getSingle();
        if (latest.read<int>('revision') == revision) {
          final working = await _read(id);
          if (working != null) {
            working['revision'] = revision;
            await _write(working, working['local_seq'] as int);
          }
          await db.customStatement(
            'UPDATE sessions SET branch_base=NULL,has_conflict=0 WHERE id=?',
            [id],
          );
        }
      }
    } else {
      if (row.read<String>('state') == 'acknowledged') {
        throw const ContractViolation();
      }
      if (result['status'] == 'conflict' &&
          (result['expected_revision'] != op['expected_revision'] ||
              result['current_revision'] == op['expected_revision'])) {
        throw const ContractViolation();
      }
      final code = result['error']['code'] as String;
      if (code == 'retired_id') {
        await _eraseRemote(id, [], routineAware: routineAware);
        return;
      }
      await db.customStatement(
        'UPDATE outbox SET state=?,last_error=? WHERE mutation_id=?',
        [result['status'], code, result['mutation_id']],
      );
      await db.customStatement(
        'UPDATE sessions SET has_conflict=1 WHERE id=?',
        [id],
      );
    }
  }

  Future<void> _eraseRemote(
    String id,
    List<String> wireIds, {
    bool routineAware = false,
  }) async {
    final ids = <String>{id, ...wireIds};
    final working = await _read(id);
    if (working != null) {
      for (final exercise in working['exercises'] as List) {
        ids.add(exercise['session_exercise_id'] as String);
        ids.addAll(
          (exercise['sets'] as List).map((s) => s['set_id'] as String),
        );
      }
    }
    if (routineAware) await _guardWorkoutRoutineIdentities(ids);
    for (final value in ids) {
      await db.customStatement(
        'INSERT OR IGNORE INTO retired_ids(id) VALUES(?)',
        [value],
      );
    }
    // Privacy erasure overrides correction and pending-branch retention.
    await db.customStatement(
      "UPDATE outbox SET state='rejected',last_error='retired_id',request_digest=coalesce(request_digest,''),operation='{}',frozen_body=NULL WHERE session_id=?",
      [id],
    );
    await db.customStatement('DELETE FROM sessions WHERE id=?', [id]);
    await db.customStatement('DELETE FROM shadows WHERE session_id=?', [id]);
    await db.customStatement('DELETE FROM bootstrap_pages');
    await db.customStatement('DELETE FROM bootstrap_stage');
  }

  Future<void> disableRemoteAccount() => db.transaction(() async {
    // Owner may already be locally locked. Never transfer or unlock this database.
    final identity = await db
        .customSelect('SELECT owner_id FROM local_identity')
        .getSingle();
    if (identity.read<String>('owner_id') != ownerId) {
      throw const ContractViolation('wrong_owner');
    }
    for (final table in [
      'account_training_preferences',
      'entry_preferences',
      'custom_exercise_definitions',
      'routine_starts',
      'routines', // Cascades to all immutable template payloads.
      'sessions',
      'shadows',
      'outbox',
      'bootstrap_pages',
      'bootstrap_stage',
      'historical_receipts',
    ]) {
      await db.customStatement('DELETE FROM $table');
    }
    await db.customStatement(
      "UPDATE sync_metadata SET remote_disabled=1,last_error='account_inactive',next_attempt=NULL",
    );
    await db.customStatement('UPDATE local_identity SET locked=1,cursor=NULL');
    await db.customStatement('UPDATE recovery_state SET current_context=NULL');
  });

  Future<void> installPull(
    PullResponseDto page, {
    required String? requestedCursor,
  }) => _installPull(page.json, requestedCursor, 1);

  Future<void> installRoutinePull(
    PullResponse3Dto page, {
    required String? requestedCursor,
  }) => _installPull(page.json, requestedCursor, 3);

  Future<void> installWorkoutEditPull(
    PullResponse5Dto page, {
    required String? requestedCursor,
  }) => _installPull(page.json, requestedCursor, 5);

  Future<void> installMeasuredWorkoutPull(
    PullResponse6Dto page, {
    required String? requestedCursor,
  }) => _installPull(page.json, requestedCursor, 6);

  Future<void> installSupersetPull(
    PullResponse7Dto page, {
    required String? requestedCursor,
  }) => _installPull(
    page.json,
    requestedCursor,
    page.json['schema_version'] as int,
  );

  Future<void> _installPull(Json page, String? requestedCursor, int contract) =>
      db.transaction(() async {
        await _guard();
        await _requireLegacySync();
        validateTransport(_syncSchema('PullResponse', contract), page);
        _ownerContext(page, contract: contract);
        final meta = await syncMetadata();
        if (meta['cursor'] != requestedCursor) {
          throw const ContractViolation('stale_page');
        }
        if (meta['generation'] != null &&
            meta['generation'] != page['generation']) {
          throw const ContractViolation('bootstrap_required');
        }
        if (meta['erasure_epoch'] != page['erasure_epoch']) {
          throw const ContractViolation('bootstrap_required');
        }
        var position = meta['position'] as int;
        for (final change in (page['changes'] as List).cast<Json>()) {
          final next = change['position'] as int;
          if (next <= position) {
            throw const ContractViolation('non_monotonic_page');
          }
          if (next != position + 1) {
            throw const ContractViolation('bootstrap_required');
          }
          if (change['redacted'] == true) {
            await _eraseRemote(
              change['aggregate_id'] as String,
              (change['retired_ids'] as List).cast<String>(),
              routineAware: contract != 1,
            );
          } else {
            final op = change['operation'] as Json;
            if (contract != 1 && op['aggregate_type'] == 'routine') {
              await _installRoutineEcho(op, change['revision'] as int);
            } else {
              validateTransport(
                contract >= 5
                    ? workoutOperationSchema(op['command'])
                    : 'Operation',
                op,
              );
              final id = op['aggregate_id'] as String;
              final revision = change['revision'] as int;
              if (revision != op['expected_revision'] + 1) {
                throw const ContractViolation();
              }
              final retired = await db
                  .customSelect(
                    'SELECT id FROM retired_ids WHERE id=?',
                    variables: [Variable(id)],
                  )
                  .getSingleOrNull();
              if (retired == null) {
                final own = await db
                    .customSelect(
                      'SELECT frozen_body FROM outbox WHERE mutation_id=?',
                      variables: [Variable(op['mutation_id'] as String)],
                    )
                    .getSingleOrNull();
                if (own != null) {
                  if (own.readNullable<String>('frozen_body') !=
                      canonicalJson(op)) {
                    throw const ContractViolation('mutation_digest_mismatch');
                  }
                  await _installAck({
                    'mutation_id': op['mutation_id'],
                    'aggregate_id': id,
                    'status': 'accepted',
                    'accepted_revision': revision,
                  }, routineAware: contract != 1);
                }
                final shadow = await db
                    .customSelect(
                      'SELECT * FROM shadows WHERE session_id=?',
                      variables: [Variable(id)],
                    )
                    .getSingleOrNull();
                if (shadow == null || shadow.read<int>('revision') < revision) {
                  if ((shadow?.read<int>('revision') ?? 0) !=
                      op['expected_revision']) {
                    throw const ContractViolation('bootstrap_required');
                  }
                  final before = shadow?.readNullable<String>('projection');
                  final projection = applyRemoteOperation(
                    before == null ? null : jsonDecode(before) as Json,
                    op,
                    transportSchemas,
                    revision: revision,
                  );
                  if (projection == null) {
                    await _eraseRemote(id, [], routineAware: contract != 1);
                  } else {
                    await _installConnectedRemote(
                      projection,
                      external: own == null,
                      routineAware: contract != 1,
                      structural: contract >= 5,
                      measurement: contract >= 6,
                    );
                  }
                }
              }
            }
          }
          position = next;
        }
        if (page['next_position'] != position ||
            page['has_more'] && (page['changes'] as List).isEmpty) {
          throw const ContractViolation();
        }
        await db.customStatement('UPDATE local_identity SET cursor=?', [
          page['next_cursor'],
        ]);
        await db.customStatement(
          'UPDATE sync_metadata SET generation=?,position=?,erasure_epoch=?',
          [page['generation'], position, page['erasure_epoch']],
        );
      });

  Future<void> _installConnectedRemote(
    Json projection, {
    required bool external,
    bool generationChanged = false,
    bool routineAware = false,
    bool refreshEqualRevision = false,
    bool structural = false,
    bool measurement = false,
  }) async {
    final schema = workoutHasMeasuredTargets(projection)
        ? 'RootProjection8'
        : projection.containsKey('supersets')
        ? 'RootProjection7'
        : measurement
        ? 'RootProjection6'
        : structural
        ? 'RootProjection5'
        : 'RootProjection';
    validateTransport(schema, projection);
    if (projection['supersets'] != null) {
      try {
        validateSupersets(
          projection['supersets'],
          (projection['exercises'] as List).cast<Json>(),
        );
      } on WorkoutValidation {
        throw const ContractViolation('invalid_remote_state');
      }
    }
    projection = contractDefaults(
      projection,
      transportSchemas[schema] as Json,
      transportSchemas,
    ) as Json;
    final unique = <String>{projection['aggregate_id'] as String};
    final completionSequences = <int>{};
    if ((projection['status'] == 'active') !=
        (projection['ended_at'] == null)) {
      throw const ContractViolation('invalid_remote_state');
    }
    for (final exercise in projection['exercises'] as List) {
      if (!unique.add(exercise['session_exercise_id'] as String)) {
        throw const ContractViolation();
      }
      for (final item in exercise['sets'] as List) {
        if (!unique.add(item['set_id'] as String)) {
          throw const ContractViolation();
        }
        final plannedLoad = item['planned']['load'];
        try {
          validatePlannedMeasurement(
            item['planned'] as Json,
            exercise['measurement_kind'],
          );
        } on WorkoutValidation {
          throw const ContractViolation('invalid_remote_state');
        }
        if (plannedLoad != null) {
          try {
            validateLoad(
              plannedLoad as Json,
              exercise['loading_basis'] as String,
            );
          } on WorkoutValidation {
            throw const ContractViolation('invalid_remote_state');
          }
        }
        if (item['observation'] != null) {
          if (!completionSequences.add(
            item['observation']['completion_seq'] as int,
          )) {
            throw const ContractViolation('invalid_remote_state');
          }
          if (item['observation']['set_id'] != item['set_id'] ||
              item['observation']['session_exercise_id'] !=
                  exercise['session_exercise_id']) {
            throw const ContractViolation('observation_identity');
          }
          try {
            validateObservation(item['observation'] as Json, exercise as Json);
          } on WorkoutValidation {
            throw const ContractViolation('invalid_remote_state');
          }
        }
      }
    }
    // Finishing requires attempted work, but a later historical correction may
    // mark every recorded set skipped without reopening the completed workout.
    // The contract above validates correction reasons. Their presence permits
    // corrected history structurally; it does not prove the earlier transition.
    if (projection['status'] == 'completed' &&
        !allSets(projection).any((s) {
          final observation = s['observation'] as Json?;
          return observation != null &&
              (observation['execution_status'] != 'skipped' ||
                  observation['correction_reason'] != null);
        })) {
      throw const ContractViolation('invalid_remote_state');
    }
    final id = projection['aggregate_id'] as String;
    final stamps = [
      projection['started_at'],
      projection['ended_at'],
      for (final item in allSets(projection))
        if (item['observation'] != null) ...[
          item['observation']['occurred_at'],
          item['observation']['recorded_at'],
        ],
    ];
    for (final stamp in stamps) {
      if (stamp != null && !isUtcInstant(stamp)) {
        throw const ContractViolation('invalid_timestamp');
      }
    }
    if (await db
            .customSelect(
              'SELECT id FROM retired_ids WHERE id=?',
              variables: [Variable(id)],
            )
            .getSingleOrNull() !=
        null) {
      throw const ContractViolation('erased_payload');
    }
    for (final value in unique) {
      if (await db
              .customSelect(
                'SELECT id FROM retired_ids WHERE id=?',
                variables: [Variable(value)],
              )
              .getSingleOrNull() !=
          null) {
        throw const ContractViolation('erased_payload');
      }
      final existing = await db
          .customSelect(
            'SELECT session_id AS root FROM exercises WHERE id=? UNION ALL SELECT e.session_id AS root FROM workout_sets s JOIN exercises e ON s.exercise_id=e.id WHERE s.id=? UNION ALL SELECT id AS root FROM sessions WHERE id=?',
            variables: [Variable(value), Variable(value), Variable(value)],
          )
          .get();
      if (existing.any((row) => row.read<String>('root') != id)) {
        throw const ContractViolation('identity_collision');
      }
    }
    if (routineAware) await _guardWorkoutRoutineIdentities(unique);
    final shadow = await db
        .customSelect(
          'SELECT revision,projection FROM shadows WHERE session_id=?',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    for (final exercise in projection['exercises'] as List) {
      final exerciseId = exercise['session_exercise_id'] as String;
      if (await db
              .customSelect(
                'SELECT id FROM workout_sets WHERE id=?',
                variables: [Variable(exerciseId)],
              )
              .getSingleOrNull() !=
          null) {
        throw const ContractViolation('identity_collision');
      }
      for (final item in exercise['sets'] as List) {
        final setId = item['set_id'] as String;
        final row = await db
            .customSelect(
              'SELECT exercise_id FROM workout_sets WHERE id=?',
              variables: [Variable(setId)],
            )
            .getSingleOrNull();
        if (row != null && row.read<String>('exercise_id') != exerciseId) {
          throw const ContractViolation('identity_collision');
        }
        if (await db
                .customSelect(
                  'SELECT id FROM exercises WHERE id=?',
                  variables: [Variable(setId)],
                )
                .getSingleOrNull() !=
            null) {
          throw const ContractViolation('identity_collision');
        }
      }
    }
    // Revisions order roots within one server timeline. A restored generation
    // can reuse or rewind them; retain divergent local work for explicit review.
    final restoredBranch =
        generationChanged &&
        shadow != null &&
        _recoveryProjection(
              shadow.readNullable<String>('projection'),
              schema: schema,
            ) !=
            _recoveryProjection(canonicalJson(projection), schema: schema);
    final shadowRevision = shadow?.read<int>('revision');
    if (shadowRevision != null &&
        shadowRevision >= projection['revision'] &&
        !(refreshEqualRevision && shadowRevision == projection['revision']) &&
        !restoredBranch) {
      return;
    }
    await db.customStatement(
      'INSERT INTO shadows(session_id,revision,projection) VALUES(?,?,?) ON CONFLICT(session_id) DO UPDATE SET revision=excluded.revision,projection=excluded.projection',
      [id, projection['revision'], canonicalJson(projection)],
    );
    final pending = await db
        .customSelect(
          "SELECT mutation_id FROM outbox WHERE session_id=? AND state!='acknowledged' LIMIT 1",
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    final drafts = await db
        .customSelect(
          'SELECT d.set_id FROM drafts d JOIN workout_sets s ON d.set_id=s.id JOIN exercises e ON s.exercise_id=e.id WHERE e.session_id=? LIMIT 1',
          variables: [Variable(id)],
        )
        .getSingleOrNull();
    final previous = await _read(id);
    if (pending != null ||
        drafts != null ||
        previous?['conflict'] == true ||
        restoredBranch) {
      if (external) {
        await db.customStatement(
          'UPDATE sessions SET has_conflict=1,branch_base=coalesce(branch_base,?) WHERE id=?',
          [shadow?.read<int>('revision') ?? 0, id],
        );
        if (generationChanged) await _pauseRestoredBranch(id);
      }
    } else {
      if (structural && previous != null) {
        await _removeAbsentWorkoutChildren(previous, projection);
      }
      await _write(projection, (previous?['local_seq'] as int? ?? 0) + 1);
    }
  }

  Future<void> _removeAbsentWorkoutChildren(Json previous, Json next) async {
    final exercises = {
      for (final exercise in (next['exercises'] as List).cast<Json>())
        exercise['session_exercise_id'],
    };
    final sets = {for (final item in allSets(next)) item['set_id']};
    for (final item in allSets(previous)) {
      if (!sets.contains(item['set_id'])) {
        await db.customStatement('DELETE FROM workout_sets WHERE id=?', [
          item['set_id'],
        ]);
      }
    }
    for (final exercise in (previous['exercises'] as List).cast<Json>()) {
      final identifier = exercise['session_exercise_id'];
      if (!exercises.contains(identifier)) {
        await db.customStatement('DELETE FROM exercises WHERE id=?', [
          identifier,
        ]);
      }
    }
  }

  Future<void> _pauseRestoredBranch(String id) async {
    // This private session marker is excluded from rendered/domain projections.
    // It remains until explicit branch resolution; historical receipts stay intact.
    await db.customStatement(
      "UPDATE sessions SET metadata=json_set(metadata,'\$._restore_conflict',1) WHERE id=?",
      [id],
    );
    await db.customStatement(
      "UPDATE outbox SET state='conflict',last_error='restore_conflict' WHERE session_id=? AND state='pending'",
      [id],
    );
  }

  String _recoveryProjection(
    String? encoded, {
    String schema = 'RootProjection',
  }) {
    if (encoded == null) return canonicalJson(null);
    final normalized = contractDefaults(
      jsonDecode(encoded),
      transportSchemas[schema] as Json,
      transportSchemas,
    ) as Json;
    for (final item in allSets(normalized)) {
      final observation = item['observation'] as Json?;
      // This optional nullable field has no exported schema default.
      observation?.putIfAbsent('correction_reason', () => null);
    }
    return canonicalJson(normalized);
  }

  Future<Json?> _stagedManifest(int contract) => db.transaction(() async {
    await _guard();
    final row = await db
        .customSelect('SELECT manifest FROM bootstrap_stage')
        .getSingleOrNull();
    if (row == null) return null;
    final raw = jsonDecode(row.read<String>('manifest')) as Json;
    if (![1, 3, 5, 6, 7, 8, 9].contains(raw['schema_version'])) {
      throw const ContractViolation('upgrade_required');
    }
    if (raw['schema_version'] != contract) {
      await discardBootstrap();
      return null;
    }
    _manifestView(raw, contract);
    return raw;
  });

  BootstrapManifestDto _manifestView(Json raw, int contract) {
    validateTransport(_syncSchema('BootstrapManifest', contract), raw);
    _ownerContext(raw, contract: contract);
    // Context-only view of identical common fields. Stored manifest/pages and
    // all frozen operations retain their exact original version and content.
    return BootstrapManifestDto.fromJson({...raw, 'schema_version': 1});
  }

  Future<BootstrapManifestDto?> stagedBootstrap() async {
    final raw = await _stagedManifest(1);
    return raw == null ? null : BootstrapManifestDto.fromJson(raw);
  }

  Future<BootstrapManifest3Dto?> stagedRoutineBootstrap() async {
    final raw = await _stagedManifest(3);
    return raw == null ? null : BootstrapManifest3Dto.fromJson(raw);
  }

  Future<BootstrapManifest5Dto?> stagedWorkoutEditBootstrap() async {
    final raw = await _stagedManifest(5);
    return raw == null ? null : BootstrapManifest5Dto.fromJson(raw);
  }

  Future<void> discardBootstrap() => db.transaction(() async {
    await _guard();
    await db.customStatement('DELETE FROM bootstrap_pages');
    await db.customStatement('DELETE FROM bootstrap_stage');
  });

  Future<void> stageBootstrap(BootstrapManifestDto manifest) =>
      _stageBootstrap(manifest.json, 1);
  Future<void> stageRoutineBootstrap(BootstrapManifest3Dto manifest) =>
      _stageBootstrap(manifest.json, 3);

  Future<void> stageWorkoutEditBootstrap(BootstrapManifest5Dto manifest) =>
      _stageBootstrap(manifest.json, 5);

  Future<void> _stageBootstrap(Json raw, int contract) =>
      db.transaction(() async {
        await _guard();
        await _requireLegacySync();
        final manifest = _manifestView(raw, contract);
        final meta = await syncMetadata();
        if (manifest.installationId != meta['installation_id'] ||
            manifest.checksums.length != manifest.pageCount ||
            manifest.erasureEpoch < (meta['erasure_epoch'] as int)) {
          throw const ContractViolation();
        }
        await discardBootstrap();
        await db.customStatement(
          'INSERT INTO bootstrap_stage(singleton,manifest) VALUES(1,?)',
          [canonicalJson(raw)],
        );
      });

  Future<Set<int>> stagedPageIndices() async => {
    for (final row
        in await db
            .customSelect('SELECT page_index FROM bootstrap_pages')
            .get())
      row.read<int>('page_index'),
  };

  Future<void> stageBootstrapPage(int index, SnapshotPageDto page) =>
      _stageBootstrapPage(index, page.json, 1);
  Future<void> stageRoutineBootstrapPage(int index, SnapshotPage3Dto page) =>
      _stageBootstrapPage(index, page.json, 3);

  Future<void> stageWorkoutEditPage(int index, SnapshotPage5Dto page) =>
      _stageBootstrapPage(index, page.json, 5);

  Future<void> _stageBootstrapPage(int index, Json raw, int contract) =>
      db.transaction(() async {
        await _guard();
        await _requireLegacySync();
        validateTransport(_syncSchema('SnapshotPage', contract), raw);
        final staged = await _stagedManifest(contract);
        final manifest = staged == null
            ? null
            : _manifestView(staged, contract);
        if (manifest == null || index < 0 || index >= manifest.pageCount) {
          throw const ContractViolation();
        }
        final bytes = utf8.encode(canonicalJson(raw));
        if (bytes.length > transportPageLimit ||
            sha256.convert(bytes).toString() != manifest.checksums[index]) {
          throw const ContractViolation('snapshot_checksum');
        }
        final otherBytes =
            (await db
                    .customSelect(
                      'SELECT coalesce(sum(length(CAST(body AS BLOB))),0) AS size FROM bootstrap_pages WHERE page_index != ?',
                      variables: [Variable(index)],
                    )
                    .getSingle())
                .read<int>('size');
        if (otherBytes + bytes.length > transportSnapshotLimit) {
          throw const ContractViolation('snapshot_capacity');
        }
        await db.customStatement(
          'INSERT INTO bootstrap_pages(page_index,body) VALUES(?,?) ON CONFLICT(page_index) DO UPDATE SET body=excluded.body',
          [index, canonicalJson(raw)],
        );
      });

  Future<void> activateBootstrap(MeResponseDto current) =>
      _activateBootstrap(current.json, 1);
  Future<void> activateRoutineBootstrap(MeResponse3Dto current) =>
      _activateBootstrap(current.json, 3);

  Future<void> activateWorkoutEditBootstrap(
    MeResponse5Dto current, {
    String? resolutionBody,
    Json? result,
  }) => db.transaction(() async {
    await _activateBootstrap(current.json, 5);
    if (resolutionBody != null) {
      await acknowledgeWorkoutResolution(resolutionBody, result!);
    }
  });

  Future<Json?> stagedMeasuredWorkoutBootstrap() => _stagedManifest(6);

  Future<void> stageMeasuredWorkoutBootstrap(BootstrapManifest6Dto manifest) =>
      _stageBootstrap(manifest.json, 6);

  Future<void> stageMeasuredWorkoutPage(int index, SnapshotPage6Dto page) =>
      _stageBootstrapPage(index, page.json, 6);

  Future<void> activateMeasuredWorkoutBootstrap(
    MeResponse6Dto current, {
    String? resolutionBody,
    Json? result,
  }) => db.transaction(() async {
    await _activateBootstrap(current.json, 6);
    if (resolutionBody != null) {
      await acknowledgeWorkoutResolution(resolutionBody, result!);
    }
  });

  Future<Json?> stagedSupersetBootstrap({int contract = 7}) =>
      _stagedManifest(contract);

  Future<void> stageSupersetBootstrap(BootstrapManifest7Dto manifest) =>
      _stageBootstrap(manifest.json, manifest.json['schema_version'] as int);

  Future<void> stageSupersetPage(
    int index,
    SnapshotPage7Dto page, {
    int contract = 7,
  }) => _stageBootstrapPage(index, page.json, contract);

  Future<void> activateSupersetBootstrap(
    MeResponse7Dto current, {
    String? resolutionBody,
    Json? result,
  }) => db.transaction(() async {
    await _activateBootstrap(
      current.json,
      current.json['schema_version'] as int,
    );
    if (resolutionBody != null) {
      await acknowledgeWorkoutResolution(resolutionBody, result!);
    }
  });

  Future<void> _activateBootstrap(
    Json rawCurrent,
    int contract,
  ) => db.transaction(() async {
    await _guard();
    await _requireLegacySync();
    validateTransport(_syncSchema('MeResponse', contract), rawCurrent);
    _ownerContext(rawCurrent, contract: contract);
    final current = MeResponseDto.fromJson({
      ...rawCurrent,
      'schema_version': 1,
    });
    final staged = await _stagedManifest(contract);
    final manifest = staged == null ? null : _manifestView(staged, contract);
    final meta = await syncMetadata();
    final generationChanged =
        meta['generation'] != null &&
        meta['generation'] != manifest?.generation;
    if (manifest == null ||
        manifest.position > current.position ||
        manifest.position < current.minimumPosition ||
        current.minimumPosition > current.position ||
        manifest.generation != current.generation ||
        manifest.erasureEpoch != current.erasureEpoch ||
        manifest.erasureEpoch < (meta['erasure_epoch'] as int) ||
        !isUtcInstant(manifest.expiresAt) ||
        !DateTime.parse(manifest.expiresAt).isAfter(now().toUtc())) {
      throw const ContractViolation('snapshot_expired');
    }
    if (contract != 1 &&
        !generationChanged &&
        manifest.position < (meta['position'] as int)) {
      // A completed newer pull has already installed authoritative state. A
      // previously downloaded snapshot cannot rewind that account cursor.
      throw const ContractViolation('stale_page');
    }
    final rows = await db
        .customSelect('SELECT * FROM bootstrap_pages ORDER BY page_index')
        .get();
    if (rows.length != manifest.pageCount) {
      throw const ContractViolation('snapshot_incomplete');
    }
    final roots = <Json>[];
    final routineFragments = <Json>[];
    final retiredRoutines = <String>{};
    final retired = <String>{};
    var size = 0;
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].read<int>('page_index') != i) throw const ContractViolation();
      final page = jsonDecode(rows[i].read<String>('body')) as Json;
      validateTransport(_syncSchema('SnapshotPage', contract), page);
      final bytes = utf8.encode(canonicalJson(page));
      if (sha256.convert(bytes).toString() != manifest.checksums[i]) {
        throw const ContractViolation('snapshot_checksum');
      }
      size += bytes.length;
      roots.addAll((page['roots'] as List).cast<Json>());
      if (contract != 1) {
        routineFragments.addAll((page['routines'] as List).cast<Json>());
      }
      retired.addAll((page['retired_ids'] as List).cast<String>());
      if (contract == 9) {
        for (final id
            in (page['retired_routine_roots'] as List).cast<String>()) {
          if (!retiredRoutines.add(id)) throw const ContractViolation();
        }
      }
    }
    if (size > transportSnapshotLimit) {
      throw const ContractViolation('snapshot_capacity');
    }
    final routineRoots = _assembleRoutineFragments(routineFragments);
    final seen = <String>{};
    final allIds = <String>{};
    for (final root in roots) {
      if (!seen.add(root['aggregate_id'] as String)) {
        throw const ContractViolation();
      }
      final identifiers = [
        root['aggregate_id'] as String,
        for (final exercise in root['exercises'] as List)
          exercise['session_exercise_id'] as String,
        for (final item in allSets(root)) item['set_id'] as String,
      ];
      for (final id in identifiers) {
        if (!allIds.add(id) || retired.contains(id)) {
          throw const ContractViolation('identity_collision');
        }
      }
    }
    for (final root in routineRoots) {
      final identifiers = [
        root['aggregate_id'] as String,
        for (final template in (root['templates'] as List).cast<Json>())
          template['template_id'] as String,
      ];
      for (final id in identifiers) {
        if (!allIds.add(id) || retired.contains(id)) {
          throw const ContractViolation('identity_collision');
        }
      }
    }
    if (!retired.toSet().containsAll(retiredRoutines)) {
      throw const ContractViolation('identity_collision');
    }
    await _removeRetiredRoutines(retiredRoutines);
    if (contract != 1) await _guardWorkoutRoutineIdentities(retired);
    // Find a local root even when the server retires one of its child identities.
    for (final row in await db.customSelect('SELECT id FROM sessions').get()) {
      final id = row.read<String>('id');
      final state = (await _read(id))!;
      final ids = {
        id,
        for (final e in state['exercises'] as List)
          e['session_exercise_id'] as String,
        for (final s in allSets(state)) s['set_id'] as String,
      };
      if (ids.any(retired.contains)) {
        await _eraseRemote(id, retired.toList(), routineAware: contract != 1);
      }
    }
    for (final id in retired) {
      await db.customStatement(
        'INSERT OR IGNORE INTO retired_ids(id) VALUES(?)',
        [id],
      );
    }
    // Save both leaves the original server revision unchanged. Refresh its
    // shadow from the authoritative snapshot even if the prior feed already
    // installed that revision. Pending work still protects the working branch.
    final pendingCopies = {
      for (final row
          in await db
              .customSelect(
                "SELECT session_id FROM workout_resolutions WHERE state='pending' "
                "AND json_extract(request_body,'\$.command')='save_both'",
              )
              .get())
        row.read<String>('session_id'),
    };
    for (final root in roots) {
      await _installConnectedRemote(
        root,
        external: true,
        generationChanged: generationChanged,
        routineAware: contract != 1,
        refreshEqualRevision: pendingCopies.contains(root['aggregate_id']),
        structural: contract >= 5,
        measurement: contract >= 6,
      );
    }
    for (final row
        in await db.customSelect('SELECT session_id FROM shadows').get()) {
      final id = row.read<String>('session_id');
      if (seen.contains(id)) continue;
      final pending = await db
          .customSelect(
            "SELECT mutation_id FROM outbox WHERE session_id=? AND state!='acknowledged' AND last_error IS NOT 'retired_id' LIMIT 1",
            variables: [Variable(id)],
          )
          .getSingleOrNull();
      if (pending != null || generationChanged) {
        await db.customStatement(
          'UPDATE sessions SET has_conflict=1,branch_base=coalesce(branch_base,(SELECT revision FROM shadows WHERE session_id=?)) WHERE id=?',
          [id, id],
        );
        if (generationChanged) await _pauseRestoredBranch(id);
      } else {
        await db.customStatement('DELETE FROM sessions WHERE id=?', [id]);
      }
      await db.customStatement('DELETE FROM shadows WHERE session_id=?', [id]);
    }
    if (contract != 1) {
      for (final root in routineRoots) {
        await _installRoutineShadow(root, generationChanged: generationChanged);
      }
      await _installMissingRoutines({
        for (final root in routineRoots) root['aggregate_id'] as String,
      }, generationChanged);
    }
    await db.customStatement('UPDATE local_identity SET cursor=?', [
      manifest.cursor,
    ]);
    await db.customStatement(
      'UPDATE sync_metadata SET generation=?,position=?,erasure_epoch=?',
      [manifest.generation, manifest.position, manifest.erasureEpoch],
    );
    await discardBootstrap();
  });
}
