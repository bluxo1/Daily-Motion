part of 'workout_repository.dart';

extension EntryPreferenceRepository on WorkoutRepository {
  Future<LocalEntryPreferences> entryPreferences() => db.transaction(() async {
    await _guard();
    final row = await db
        .customSelect(
          'SELECT local_revision,unit,effort_scale,focus FROM entry_preferences WHERE owner_id=?',
          variables: [Variable(ownerId)],
        )
        .getSingleOrNull();
    if (row == null) return const LocalEntryPreferences();
    final unit = row.readNullable<String>('unit');
    final scale = row.readNullable<String>('effort_scale');
    final revision = row.read<int>('local_revision');
    final focus = row.readNullable<String>('focus');
    LocalEntryPreferences.validate(unit, scale, focus);
    if (revision < 1) {
      throw const FormatException('Unsupported preference revision.');
    }
    return LocalEntryPreferences(
      revision: revision,
      unit: unit,
      effortScale: scale,
      focus: focus,
    );
  });

  Future<LocalEntryPreferences> saveLocalEntryPreferences({
    required int expectedRevision,
    required String? unit,
    required String? effortScale,
    required String? focus,
  }) => db.transaction(() async {
    await _guard();
    LocalEntryPreferences.validate(unit, effortScale, focus);
    final current = await entryPreferences();
    if (expectedRevision != current.revision) {
      throw const EntryPreferenceConflict();
    }
    if (unit == current.unit &&
        effortScale == current.effortScale &&
        focus == current.focus) {
      return current;
    }
    final revision = current.revision + 1;
    await db.customStatement(
      'UPDATE account_training_preferences SET use_account=0 WHERE owner_id=?',
      [ownerId],
    );
    await db.customStatement(
      'INSERT INTO entry_preferences(owner_id,local_revision,unit,effort_scale,focus) VALUES(?,?,?,?,?) '
      'ON CONFLICT(owner_id) DO UPDATE SET local_revision=excluded.local_revision,unit=excluded.unit,effort_scale=excluded.effort_scale,focus=excluded.focus',
      [ownerId, revision, unit, effortScale, focus],
    );
    return LocalEntryPreferences(
      revision: revision,
      unit: unit,
      effortScale: effortScale,
      focus: focus,
    );
  });
}
