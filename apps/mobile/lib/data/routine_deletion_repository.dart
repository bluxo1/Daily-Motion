part of 'workout_repository.dart';

extension RoutineDeletionRepository on WorkoutRepository {
  Future<QueryRow?> _routineDeletion(String id) => db
      .customSelect(
        'SELECT * FROM routine_deletions WHERE owner_id=? AND routine_id=?',
        variables: [Variable(ownerId), Variable(id)],
      )
      .getSingleOrNull();

  Future<QueryRow?> _routineDeletionMutation(String mutation) => db
      .customSelect(
        'SELECT * FROM routine_deletions WHERE owner_id=? AND mutation_id=?',
        variables: [Variable(ownerId), Variable(mutation)],
      )
      .getSingleOrNull();

  Future<int> routineDeletionPendingCount() => db.transaction(() async {
    await _guard();
    final result = await db
        .customSelect(
          "SELECT count(*) AS total FROM routine_deletions WHERE owner_id=? AND status='pending'",
          variables: [Variable(ownerId)],
        )
        .getSingle();
    return result.read<int>('total');
  });

  Future<void> _requireRoutineAvailable(String id) async {
    require(
      await _routineDeletion(id) == null,
      'Review the pending routine deletion first.',
    );
  }

  Future<Json?> routineDeletionDetails(String id) => db.transaction(() async {
    await _guard();
    final deletion = await _routineDeletion(id);
    if (deletion == null) return null;
    final state = await _routineSyncRow(id);
    final encoded = state?.readNullable<String>('server_shadow');
    final shadow = encoded == null ? null : jsonDecode(encoded) as Json;
    final templates = shadow?['templates'] as List?;
    return {
      'status': deletion.read<String>('status'),
      'revision': state?.read<int>('server_revision'),
      'name': templates?.last['prescription']['name'],
      'can_delete_latest':
          state != null &&
          state.read<int>('server_revision') > 0 &&
          state.read<int>('server_revision') >=
              deletion.read<int>('minimum_review_revision') &&
          state.read<int>('has_conflict') == 0 &&
          await _routineUndelivered(id) == 0,
      'generation': (await syncMetadata())['generation'],
      'mutation_id': deletion.read<String>('mutation_id'),
    };
  });

  Future<void> deleteRoutine(SavedRoutine reviewed) async {
    await db.transaction(() async {
      await _guard();
      require(reviewed.ownerId == ownerId, 'Switch back to the routine owner.');
      final activeDeletion = await _routineDeletion(reviewed.id);
      if (activeDeletion?.read<String>('status') == 'pending') return;
      await _requireRoutineAvailable(reviewed.id);
      final current = await _routine(reviewed.id);
      require(
        current?.localRevision == reviewed.localRevision &&
            current?.templateId == reviewed.templateId,
        'The routine changed. Reopen it to confirm deletion.',
      );
      final state = (await _routineSyncRow(reviewed.id))!;
      require(
        state.read<int>('has_conflict') == 0,
        'Review the routine edit conflict before deleting.',
      );
      final revision = state.read<int>('server_revision');
      final pending = await _routineUndelivered(reviewed.id);
      // A never-sent creation cannot exist on another installation.
      if (revision == 0 &&
          await db
                  .customSelect(
                    'SELECT 1 FROM routine_mutations WHERE owner_id=? AND routine_id=? AND frozen_body IS NOT NULL LIMIT 1',
                    variables: [Variable(ownerId), Variable(reviewed.id)],
                  )
                  .getSingleOrNull() ==
              null) {
        await db.customStatement(
          'INSERT OR IGNORE INTO retired_ids(id) VALUES(?)',
          [reviewed.id],
        );
        await db.customStatement(
          'DELETE FROM routines WHERE owner_id=? AND id=?',
          [ownerId, reviewed.id],
        );
        return;
      }
      await _queueRoutineDeletion(reviewed.id, revision + pending);
    });
    _signalCommit(Duration.zero);
  }

  Future<void> reviewRoutineDeletion(
    String id,
    Json reviewed, {
    required bool deleteLatest,
  }) async {
    await db.transaction(() async {
      await _guard();
      final deletion = await _routineDeletion(id);
      final state = await _routineSyncRow(id);
      final generation = (await syncMetadata())['generation'];
      require(
        deletion != null &&
            deletion.read<String>('status') != 'pending' &&
            deletion.read<String>('mutation_id') == reviewed['mutation_id'] &&
            state?.read<int>('server_revision') == reviewed['revision'] &&
            generation == reviewed['generation'],
        'The deletion changed. Review it again.',
      );
      if (deleteLatest) {
        require(
          state!.read<int>('server_revision') > 0 &&
              state.read<int>('server_revision') >=
                  deletion!.read<int>('minimum_review_revision') &&
              state.read<int>('has_conflict') == 0 &&
              await _routineUndelivered(id) == 0,
          'Synchronize and review any routine edit conflict before deleting.',
        );
      }
      await db.customStatement(
        'DELETE FROM routine_deletions WHERE owner_id=? AND routine_id=?',
        [ownerId, id],
      );
      if (deleteLatest) {
        await _queueRoutineDeletion(id, reviewed['revision'] as int);
      }
    });
    _signalCommit(Duration.zero);
  }

  Future<void> _queueRoutineDeletion(String id, int expected) async {
    final metadata = await syncMetadata();
    final generation = metadata['generation'] as String?;
    require(generation != null, 'Synchronize this routine before deleting it.');
    final now = DateTime.now().toUtc().toIso8601String();
    final mutation = newId();
    final body = canonicalJson({
      'mutation_id': mutation,
      'installation_id': metadata['installation_id'],
      'aggregate_type': 'routine',
      'aggregate_id': id,
      'expected_revision': expected,
      'expected_generation': generation,
      'command': 'delete_routine',
      'occurred_at': now,
      'recorded_at': now,
      'payload': <String, Object?>{},
    });
    await db.customStatement(
      "INSERT INTO routine_deletions(owner_id,routine_id,mutation_id,expected_revision,generation,body,status) VALUES(?,?,?,?,?,?,'pending')",
      [ownerId, id, mutation, expected, generation, body],
    );
  }

  Future<void> _updateRoutineDeletion(
    String id,
    int serverRevision, {
    bool generationChanged = false,
  }) => db.customStatement(
    "UPDATE routine_deletions SET status='conflict' WHERE owner_id=? AND routine_id=? AND status='pending' AND (expected_revision<? OR ?=1)",
    [ownerId, id, serverRevision, generationChanged ? 1 : 0],
  );

  Future<void> _installRoutineDeletionResult(QueryRow row, Json result) async {
    if (result['aggregate_id'] != row.read<String>('routine_id') ||
        result['status'] == 'conflict' &&
            result['expected_revision'] != row.read<int>('expected_revision')) {
      throw const ContractViolation();
    }
    // A successful erasure advances the epoch, so bootstrap installs it before
    // an acknowledgement can be applied. Keep the command for exact retries.
    if (result['status'] != 'conflict' && result['status'] != 'rejected') {
      throw const ContractViolation('bootstrap_required');
    }
    await db.customStatement(
      'UPDATE routine_deletions SET status=?,minimum_review_revision=? WHERE owner_id=? AND mutation_id=?',
      [
        result['status'],
        result['current_revision'] ?? 0,
        ownerId,
        result['mutation_id'],
      ],
    );
  }

  Future<void> _removeRetiredRoutines(Set<String> ids) async {
    for (final id in ids) {
      final collision = await db
          .customSelect(
            'SELECT 1 AS used FROM sessions WHERE id=? '
            'UNION ALL SELECT 1 FROM exercises WHERE id=? '
            'UNION ALL SELECT 1 FROM workout_sets WHERE id=? LIMIT 1',
            variables: [Variable(id), Variable(id), Variable(id)],
          )
          .getSingleOrNull();
      if (collision != null) {
        throw const ContractViolation('identity_collision');
      }
      await db.customStatement(
        'DELETE FROM routines WHERE owner_id=? AND id=?',
        [ownerId, id],
      );
    }
  }
}
