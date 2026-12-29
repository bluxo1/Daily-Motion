part of 'workout_repository.dart';

extension PrivacyRepository on WorkoutRepository {
  Future<Json> exportDeviceTraining() => db.transaction(() async {
    await _guard();
    Future<List<Json>> rows(String sql, Set<String> jsonColumns) async => [
      for (final row in await db.customSelect(sql).get())
        {
          for (final entry in row.data.entries)
            entry.key: jsonColumns.contains(entry.key) && entry.value is String
                ? jsonDecode(entry.value as String)
                : entry.value,
        },
    ];
    final meta = await db
        .customSelect('SELECT generation,erasure_epoch FROM sync_metadata')
        .getSingle();
    return {
      'source': 'device',
      'owner_id': ownerId,
      'generation': meta.readNullable<String>('generation'),
      'erasure_epoch': meta.read<int>('erasure_epoch'),
      'exported_at': now().toUtc().toIso8601String(),
      'workouts': await workouts(),
      'observations': await rows(
        'SELECT session_id,local_seq,set_id,payload FROM local_observations ORDER BY session_id,local_seq',
        {'payload'},
      ),
      'routine_templates': await rows(
        'SELECT id,routine_id,local_revision,prescription FROM workout_templates ORDER BY routine_id,local_revision',
        {'prescription'},
      ),
      'routines': await rows(
        'SELECT id,current_template_id,local_revision FROM routines ORDER BY id',
        {},
      ),
      'private_notes': await rows(
        'SELECT session_id,revision,body FROM workout_notes WHERE body IS NOT NULL ORDER BY session_id',
        {},
      ),
      'drafts': await rows(
        'SELECT set_id,values_json FROM drafts ORDER BY set_id',
        {'values_json'},
      ),
      'custom_exercises': await rows(
        'SELECT variant_id,definition_revision,definition FROM custom_exercise_definitions ORDER BY variant_id,definition_revision',
        {'definition'},
      ),
      'entry_preferences': await rows(
        'SELECT unit,effort_scale,focus FROM entry_preferences',
        {},
      ),
      'account_preferences': await rows(
        'SELECT cloud,pending_body,use_account FROM account_training_preferences',
        {'cloud', 'pending_body'},
      ),
    };
  });

  /// A root without a shadow may still have a frozen create in flight.
  /// Only a never-prepared local workout can be erased without cloud confirmation.
  Future<bool> eraseNeverSentWorkout(String id, int reviewedSequence) async {
    final erased = await db.transaction(() async {
      await _guard();
      final workout = await _read(id);
      require(
        workout != null && workout['local_seq'] == reviewedSequence,
        'The workout changed. Review it before deleting.',
      );
      if (await db
              .customSelect(
                'SELECT 1 FROM shadows WHERE session_id=? '
                'UNION ALL SELECT 1 FROM outbox WHERE session_id=? '
                "AND (frozen_body IS NOT NULL OR request_digest IS NOT NULL OR state!='pending') LIMIT 1",
                variables: [Variable(id), Variable(id)],
              )
              .getSingleOrNull() !=
          null) {
        return false;
      }
      await _eraseRemote(id, [], routineAware: true);
      return true;
    });
    if (erased && !_commits.isClosed) _commits.add(null);
    return erased;
  }

  Future<({int revision, String generation, String installationId})?>
  workoutErasureBase(String id, int reviewedSequence) =>
      db.transaction(() async {
        await _guard();
        final workout = await _read(id);
        require(
          workout != null && workout['local_seq'] == reviewedSequence,
          'The workout changed. Review it before deleting.',
        );
        final state = await db
            .customSelect(
              'SELECT revision,generation,installation_id FROM shadows CROSS JOIN sync_metadata CROSS JOIN local_identity '
              'WHERE session_id=? AND projection IS NOT NULL AND generation IS NOT NULL',
              variables: [Variable(id)],
            )
            .getSingleOrNull();
        if (state == null) return null;
        return (
          revision: state.read<int>('revision'),
          generation: state.read<String>('generation'),
          installationId: state.read<String>('installation_id'),
        );
      });

  Future<void> installWorkoutErasure(String id) => db.transaction(() async {
    await _guard();
    await _eraseRemote(id, [], routineAware: true);
  });
}
