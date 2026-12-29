part of 'workout_repository.dart';

enum RoutineResolutionChoice { keepLocal, keepRemote, saveBoth }

class RoutineConflictReview {
  final SavedRoutine local;
  final RoutinePlan? cloudPlan;
  final String? cloudTemplateId;
  final String? generation;

  const RoutineConflictReview._(
    this.local,
    this.cloudPlan,
    this.cloudTemplateId,
    this.generation,
  );
}

extension RoutineConflictResolution on WorkoutRepository {
  Future<RoutineConflictReview?> routineConflictReview(String id) =>
      db.transaction(() async {
        await _guard();
        return _routineConflictReview(id);
      });

  Future<RoutineConflictReview?> _routineConflictReview(String id) async {
    final state = await _routineSyncRow(id);
    if (state == null || state.read<int>('has_conflict') == 0) return null;
    final local = (await _routine(id))!;
    final shadow = state.readNullable<String>('server_shadow');
    final cloud = shadow == null
        ? null
        : ((jsonDecode(shadow) as Json)['templates'] as List).last as Json;
    return RoutineConflictReview._(
      local,
      cloud == null
          ? null
          : RoutinePlan.fromJson(cloud['prescription'] as Json),
      cloud?['template_id'] as String?,
      (await syncMetadata())['generation'] as String?,
    );
  }

  /// Returns the new routine ID for Save both, including on an exact retry.
  /// The decision, archive and any new publication commit together offline.
  Future<String?> resolveRoutineConflict(
    RoutineConflictReview reviewed,
    RoutineResolutionChoice choice,
  ) async {
    final watch = Stopwatch()..start();
    var changed = false;
    final copyId = await db.transaction(() async {
      await _guard();
      final local = reviewed.local;
      require(
        local.ownerId == ownerId,
        'This routine belongs to another account.',
      );
      final id = local.id;
      final cloudId = reviewed.cloudTemplateId;
      require(cloudId != null, 'Download the cloud plan before resolving.');
      const stale =
          'This routine changed. Reopen the conflict to review both plans.';
      final previous = await db
          .customSelect(
            'SELECT * FROM routine_resolutions WHERE owner_id=? AND routine_id=? AND local_revision=?',
            variables: [
              Variable(ownerId),
              Variable(id),
              Variable(local.localRevision),
            ],
          )
          .getSingleOrNull();
      if (previous != null) {
        require(
          previous.read<String>('decision') == choice.name &&
              previous.readNullable<String>('generation') ==
                  reviewed.generation &&
              previous.read<String>('cloud_template_id') == cloudId &&
              previous.read<String>('local_template_id') == local.templateId,
          stale,
        );
        return previous.readNullable<String>('copy_id');
      }
      final current = await _routineConflictReview(id);
      require(
        current != null &&
            current.local.localRevision == local.localRevision &&
            current.local.templateId == local.templateId &&
            current.cloudTemplateId == cloudId &&
            current.generation == reviewed.generation,
        stale,
      );

      final pending = await db
          .customSelect(
            "SELECT * FROM routine_mutations WHERE owner_id=? AND routine_id=? AND state!='acknowledged' ORDER BY local_sequence",
            variables: [Variable(ownerId), Variable(id)],
          )
          .get();
      final copy = choice == RoutineResolutionChoice.saveBoth ? newId() : null;
      await db.customStatement(
        'INSERT INTO routine_resolutions(owner_id,routine_id,local_revision,decision,generation,cloud_template_id,local_template_id,copy_id,archived_mutations) VALUES(?,?,?,?,?,?,?,?,?)',
        [
          ownerId,
          id,
          local.localRevision,
          choice.name,
          reviewed.generation,
          cloudId,
          local.templateId,
          copy,
          canonicalJson([for (final row in pending) row.data]),
        ],
      );
      await db.customStatement(
        "DELETE FROM routine_mutations WHERE owner_id=? AND routine_id=? AND state!='acknowledged'",
        [ownerId, id],
      );
      await db.customStatement(
        'UPDATE routine_sync_state SET has_conflict=0 WHERE owner_id=? AND routine_id=?',
        [ownerId, id],
      );

      if (choice == RoutineResolutionChoice.keepLocal) {
        // The normal publication freezes against the reviewed cloud head. A
        // concurrent server edit will conflict again by revision or lineage.
        await _writeRoutineTemplate(id, local, canonicalJson(local.plan.json));
      } else {
        await _adoptRoutineHead(id, reviewed: true);
        if (copy != null) {
          require(_isRoutineUuid(copy), 'Use a stable lowercase routine UUID.');
          await _guardRoutineIdentity(copy, copy, root: true);
          // Exercise and set IDs are scoped to each template prescription.
          // Keeping them preserves ordered group membership byte for byte.
          await _writeRoutineTemplate(
            copy,
            null,
            canonicalJson(local.plan.json),
          );
        }
      }
      changed = true;
      return copy;
    });
    watch.stop();
    if (changed) _signalCommit(watch.elapsed);
    return copyId;
  }
}
