part of 'workout_repository.dart';

typedef AccountPreferenceState = ({
  Json? cloud,
  String? pending,
  bool conflicted,
  bool discover,
  bool useAccount,
});

extension AccountPreferenceStateView on AccountPreferenceState {
  String? get setup => cloud?['setup'] as String?;
  String? get uploadBody => conflicted ? null : pending;
  Json? get pendingChoices =>
      pending == null ? null : jsonDecode(pending!) as Json;
  bool get setupRequired =>
      discover ||
      (setup == 'required' &&
          (conflicted || pendingChoices?['action'] != 'save'));
}

extension AccountPreferenceRepository on WorkoutRepository {
  Future<AccountPreferenceState> accountPreferences() =>
      db.transaction(() async {
        await _guard();
        final row = await db
            .customSelect(
              'SELECT * FROM account_training_preferences WHERE owner_id=?',
              variables: [Variable(ownerId)],
            )
            .getSingleOrNull();
        final encoded = row?.readNullable<String>('cloud');
        return (
          cloud: encoded == null ? null : jsonDecode(encoded) as Json,
          pending: row?.readNullable<String>('pending_body'),
          conflicted: row?.read<int>('conflicted') == 1,
          discover: row?.read<int>('discover') == 1,
          useAccount: row?.read<int>('use_account') == 1,
        );
      });

  Future<void> requirePreferenceDiscovery() => db.transaction(() async {
    await _guard();
    await db.customStatement(
      'INSERT OR IGNORE INTO account_training_preferences(owner_id,discover) VALUES(?,1)',
      [ownerId],
    );
  });

  Future<bool> installAccountPreferences(Json cloud) =>
      db.transaction(() async {
        final current = await accountPreferences();
        return _storeAccountPreferences(cloud, current);
      });

  Future<bool> _storeAccountPreferences(
    Json cloud,
    AccountPreferenceState current,
  ) async {
    validateTransport('TrainingPreferencesState', cloud);
    if (cloud['owner_id'] != ownerId) {
      throw const ContractViolation('wrong_owner');
    }
    final prior = current.cloud;
    if (prior != null &&
        prior['generation'] == cloud['generation'] &&
        (prior['revision'] as int) > (cloud['revision'] as int)) {
      return false;
    }
    final body = canonicalJson(cloud);
    if (prior != null && canonicalJson(prior) == body && !current.discover) {
      return false;
    }
    await db.customStatement(
      'INSERT INTO account_training_preferences(owner_id,cloud) VALUES(?,?) '
      'ON CONFLICT(owner_id) DO UPDATE SET cloud=excluded.cloud,discover=0',
      [ownerId, body],
    );
    return true;
  }

  Future<void> queueAccountPreferences({
    required Json reviewed,
    required bool skip,
    String? unit,
    String? focus,
    String? effortScale,
  }) async {
    await db.transaction(() async {
      final current = await accountPreferences();
      final cloud = current.cloud;
      if (cloud == null ||
          canonicalJson(cloud) != canonicalJson(reviewed) ||
          current.uploadBody != null) {
        throw const EntryPreferenceConflict();
      }
      final command = <String, dynamic>{
        'action': skip ? 'skip' : 'save',
        'expected_revision': cloud['revision'],
        'expected_generation': cloud['generation'],
        'mutation_id': newId(),
        if (!skip) ...{
          'unit': unit,
          'focus': focus,
          'effort_scale': effortScale,
        },
      };
      validateTransport(
        skip ? 'SkipTrainingPreferences' : 'SaveTrainingPreferences',
        command,
      );
      if (skip && cloud['setup'] != 'optional') {
        throw const EntryPreferenceConflict();
      }
      await db.customStatement(
        'UPDATE account_training_preferences SET pending_body=?,conflicted=0,'
        'use_account=CASE WHEN ?=0 THEN 1 ELSE use_account END WHERE owner_id=?',
        [canonicalJson(command), skip ? 1 : 0, ownerId],
      );
    });
    if (!_commits.isClosed) _commits.add(null);
  }

  Future<void> installAccountPreferenceResult(String body, Json result) =>
      db.transaction(() async {
        final current = await accountPreferences();
        if (current.uploadBody != body) return;
        validateTransport('TrainingPreferencesResult', result);
        final cloud = result['preferences'] as Json;
        final conflicted = result['status'] == 'conflict';
        final sent = jsonDecode(body) as Json;
        if (!conflicted &&
            (cloud['generation'] != sent['expected_generation'] ||
                cloud['revision'] != (sent['expected_revision'] as int) + 1)) {
          throw const ContractViolation();
        }
        await _storeAccountPreferences(cloud, current);
        await db.customStatement(
          'UPDATE account_training_preferences SET pending_body=?,conflicted=? WHERE owner_id=?',
          [conflicted ? body : null, conflicted ? 1 : 0, ownerId],
        );
      });

  Future<void> useConfirmedAccountPreferences(
    String reviewedBody,
    Json reviewedCloud,
  ) => db.transaction(() async {
    final current = await accountPreferences();
    if (!current.conflicted ||
        current.pending != reviewedBody ||
        canonicalJson(current.cloud) != canonicalJson(reviewedCloud)) {
      throw const EntryPreferenceConflict();
    }
    await db.customStatement(
      'UPDATE account_training_preferences SET pending_body=NULL,conflicted=0,use_account=1 WHERE owner_id=?',
      [ownerId],
    );
  });

  Future<LocalEntryPreferences> effectiveEntryPreferences() =>
      db.transaction(() async {
        final device = await entryPreferences();
        final account = await accountPreferences();
        if (!account.useAccount && device.revision > 0) return device;
        final pending = account.pendingChoices;
        final selected = pending?['action'] == 'save' ? pending : account.cloud;
        return selected == null
            ? device
            : LocalEntryPreferences(
                unit: selected['unit'] as String?,
                focus: selected['focus'] as String?,
                effortScale: selected['effort_scale'] as String?,
              );
      });
}
