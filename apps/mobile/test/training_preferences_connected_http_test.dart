import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'support/owned_fixture.dart';

class DropPreferenceReply extends HttpSyncTransport {
  DropPreferenceReply(super.base, super.accessToken)
    : super(allowLoopbackHttp: true);
  bool drop = false;
  final bodies = <String>[];
  final statuses = <String>[];

  @override
  Future<SyncTransport> beginCycle() async => this;

  @override
  Future<TrainingPreferencesResultDto> saveTrainingPreferences(
    String body,
  ) async {
    bodies.add(body);
    final result = await super.saveTrainingPreferences(body);
    statuses.add(result.json['status'] as String);
    if (drop) {
      drop = false;
      throw const SyncFailure('response_lost', retryable: true);
    }
    return result;
  }
}

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'training preferences restore across HTTP clients with owner CAS',
    () async {
      final base = Uri.parse(endpoint!);
      final first = DropPreferenceReply(
        base,
        () async => env['DM_SYNC_TOKEN_B'],
      );
      final legacy = HttpSyncTransport(
        base,
        () async => env['DM_SYNC_TOKEN'],
        allowLoopbackHttp: true,
      );
      final peer = HttpSyncTransport(
        base,
        () async => env['DM_SYNC_TOKEN_B'],
        allowLoopbackHttp: true,
      );
      addTearDown(first.close);
      addTearDown(legacy.close);
      addTearDown(peer.close);
      final owner = (await first.initializeAccount()).ownerId;
      final directory = await Directory.systemTemp.createTemp(
        'connected-account-preferences-',
      );
      addTearDown(
        () => deleteOwnedTemporaryDirectory(
          directory,
          'connected-account-preferences-',
        ),
      );
      final file = File('${directory.path}/owner.sqlite');
      var db = TrainingDatabase.open(file);
      var repo = WorkoutRepository(db, owner);
      await repo.initialize();
      var sync = SyncCoordinator(repo, first, accountPreferencesEnabled: true);
      addTearDown(() async {
        await sync.close();
        repo.dispose();
        await db.close();
      });
      await repo.requirePreferenceDiscovery();
      await sync.synchronize(force: true);
      final before = (await repo.accountPreferences()).cloud!;
      expect(before['owner_id'], owner);
      expect(before['setup'], 'required');
      expect((await repo.accountPreferences()).setupRequired, true);
      expect((await legacy.trainingPreferences()).json['setup'], 'optional');

      sync.foreground(false);
      await repo.queueAccountPreferences(
        reviewed: before,
        skip: false,
        unit: 'lb',
        focus: 'strength',
        effortScale: 'rpe',
      );
      final frozen = (await repo.accountPreferences()).pending!;
      expect(first.bodies, isEmpty);
      expect((await repo.accountPreferences()).setupRequired, false);
      await sync.close();
      repo.dispose();
      await db.close();
      db = TrainingDatabase.open(file);
      repo = WorkoutRepository(db, owner);
      await repo.initialize();
      sync = SyncCoordinator(repo, first, accountPreferencesEnabled: true);
      expect((await repo.accountPreferences()).uploadBody, frozen);
      first.drop = true;
      await sync.synchronize(force: true);
      expect((await repo.accountPreferences()).uploadBody, frozen);
      await sync.synchronize(force: true);
      expect(first.bodies, [frozen, frozen]);
      expect(first.statuses, ['accepted', 'duplicate']);
      expect((await repo.accountPreferences()).pending, isNull);

      final reinstalled = TrainingDatabase.open(
        File('${directory.path}/second.sqlite'),
      );
      final other = WorkoutRepository(reinstalled, owner);
      await other.initialize();
      final otherSync = SyncCoordinator(
        other,
        peer,
        accountPreferencesEnabled: true,
      );
      addTearDown(() async {
        await otherSync.close();
        other.dispose();
        await reinstalled.close();
      });
      await otherSync.synchronize(force: true);
      expect((await other.accountPreferences()).setup, 'complete');
      expect((await other.effectiveEntryPreferences()).unit, 'lb');
      expect((await other.effectiveEntryPreferences()).effortScale, 'rpe');

      final reviewed = (await repo.accountPreferences()).cloud!;
      await repo.queueAccountPreferences(
        reviewed: reviewed,
        skip: false,
        unit: 'lb',
        focus: 'hypertrophy',
        effortScale: null,
      );
      final revised = await peer.saveTrainingPreferences(
        canonicalJson({
          'action': 'save',
          'mutation_id': const Uuid().v4(),
          'expected_revision': reviewed['revision'],
          'expected_generation': reviewed['generation'],
          'unit': 'kg',
          'focus': 'strength',
          'effort_scale': 'rir',
        }),
      );
      expect(revised.json['status'], 'accepted');
      await sync.synchronize(force: true);
      final conflict = await repo.accountPreferences();
      expect(conflict.conflicted, true);
      expect(conflict.pendingChoices?['focus'], 'hypertrophy');
      expect(conflict.cloud?['unit'], 'kg');
      await repo.useConfirmedAccountPreferences(
        conflict.pending!,
        conflict.cloud!,
      );
      expect((await repo.effectiveEntryPreferences()).unit, 'kg');
      expect((await legacy.trainingPreferences()).json['unit'], isNull);
      expect((await legacy.me()).schemaVersion, 1);
    },
    skip: endpoint == null,
  );
}
