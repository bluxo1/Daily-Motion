import 'dart:io';

import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'training preferences restore across HTTP clients with owner CAS',
    () async {
      final base = Uri.parse(endpoint!);
      HttpSyncTransport client(String token) => HttpSyncTransport(
        base,
        () async => env[token],
        allowLoopbackHttp: true,
      );
      final first = client('DM_SYNC_TOKEN_B');
      final reinstall = client('DM_SYNC_TOKEN_B');
      final legacy = client('DM_SYNC_TOKEN');
      addTearDown(first.close);
      addTearDown(reinstall.close);
      addTearDown(legacy.close);
      final account = await first.initializeAccount();
      final before = (await first.trainingPreferences()).json;
      expect(before['owner_id'], account.ownerId);
      expect(before['setup'], 'required');
      expect(before['unit'], isNull);
      expect((await legacy.trainingPreferences()).json['setup'], 'optional');
      final body = canonicalJson({
        'action': 'save',
        'mutation_id': const Uuid().v4(),
        'expected_revision': before['revision'],
        'expected_generation': before['generation'],
        'unit': 'lb',
        'focus': 'strength',
        'effort_scale': 'rpe',
      });
      final accepted = (await first.saveTrainingPreferences(body)).json;
      expect(accepted['status'], 'accepted');
      expect(
        (await reinstall.trainingPreferences()).json,
        accepted['preferences'],
      );
      expect(
        (await reinstall.saveTrainingPreferences(body)).json['status'],
        'duplicate',
      );
      final stale = (await reinstall.saveTrainingPreferences(
        canonicalJson({
          'action': 'save',
          'mutation_id': const Uuid().v4(),
          'expected_revision': before['revision'],
          'expected_generation': before['generation'],
          'unit': 'kg',
          'focus': 'hypertrophy',
          'effort_scale': 'rir',
        }),
      )).json;
      expect(stale, {...accepted, 'status': 'conflict'});
      expect((await legacy.trainingPreferences()).json['unit'], isNull);
      expect((await legacy.me()).schemaVersion, 1);
    },
    skip: endpoint == null,
  );
}
