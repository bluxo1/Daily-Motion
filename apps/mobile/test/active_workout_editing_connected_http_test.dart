import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/domain/exercise_catalog.dart';
import 'package:daily_motion/sync/contract_validation.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'repository_test.dart' show fixture;
import 'support/owned_fixture.dart';

class _DropStructuralAcknowledgement extends HttpSyncTransport {
  _DropStructuralAcknowledgement(super.base, super.accessToken)
    : super(allowLoopbackHttp: true, structuralWorkoutSyncEnabled: true);

  final bodies = <String>[];
  var dropNext = true;

  @override
  Future<SyncTransport> beginCycle() async => this;

  @override
  Future<Json> resolveWorkoutV5(String frozenBody) async {
    bodies.add(frozenBody);
    final result = await super.resolveWorkoutV5(frozenBody);
    if (dropNext) {
      dropNext = false;
      throw const SyncFailure('connection_dropped', retryable: true);
    }
    return result;
  }
}

Object? _withoutOptionalNulls(Object? value) => switch (value) {
  final Json map => {
    for (final field in map.entries)
      if (field.value != null) field.key: _withoutOptionalNulls(field.value),
  },
  final List values => values.map(_withoutOptionalNulls).toList(),
  _ => value,
};

void main() {
  final env = Platform.environment;
  final endpoint = env['DM_SYNC_ENDPOINT'];
  test(
    'v5 active workout feed and snapshot agree and older clients refuse safely',
    () async {
      final base = Uri.parse(endpoint!);
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      final token = env['DM_SYNC_TOKEN']!;
      Future<({int status, Json data})> request(
        String path, {
        Json? body,
        Map<String, String>? query,
      }) async {
        final req = await client.openUrl(
          body == null ? 'GET' : 'POST',
          base.replace(path: path, queryParameters: query),
        );
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        if (body != null) {
          req.headers.contentType = ContentType.json;
          req.add(utf8.encode(canonicalJson(body)));
        }
        final response = await req.close();
        return (
          status: response.statusCode,
          data: jsonDecode(await utf8.decoder.bind(response).join()) as Json,
        );
      }

      const uuid = Uuid();
      final seed = fixture();
      final root = uuid.v4();
      Json edit(String command, int revision, Json payload) => {
        ...seed,
        'aggregate_id': root,
        'mutation_id': uuid.v4(),
        'command': command,
        'expected_revision': revision,
        'payload': payload,
      };
      Json exercise() {
        final planned = copyJson(seed['payload']['exercises'][0] as Json);
        planned['session_exercise_id'] = uuid.v4();
        for (final set in planned['sets'] as List) {
          set['set_id'] = uuid.v4();
        }
        return planned;
      }

      Future<Json> push(Json operation) async {
        final body = {
          'schema_version': 5,
          'operations': [operation],
        };
        validateTransport('PushRequest5', body);
        final response = await request('/v5/sync/push', body: body);
        expect(response.status, 200);
        return PushResponse5Dto.fromJson(response.data).results.single as Json;
      }

      expect((await request('/v1/me')).status, 200);
      final empty = edit('create_empty_session', 0, {
        'name': 'Genuinely empty',
        'timezone': 'UTC',
        'exercises': [],
      });
      expect((await push(empty))['accepted_revision'], 1);
      expect((await push(empty))['status'], 'duplicate');
      final first = exercise();
      final second = exercise();
      final replacement = exercise();
      final firstId = first['session_exercise_id'];
      final secondId = second['session_exercise_id'];
      expect(
        (await push(edit('add_exercise', 1, {'exercise': first})))['status'],
        'accepted',
      );
      expect(
        (await push(edit('add_exercise', 2, {'exercise': second})))['status'],
        'accepted',
      );
      expect(
        (await push(
          edit('record_set', 3, {
            'session_exercise_id': firstId,
            'set_id': first['sets'][0]['set_id'],
            'execution_status': 'completed',
            'actual': {
              'load': {
                'value': '60',
                'unit': 'kg',
                'basis': first['loading_basis'],
              },
              'reps': 5,
              'rep_convention': first['rep_convention'],
            },
            'completion_seq': 1,
            'order_source': 'logged',
          }),
        ))['status'],
        'accepted',
      );
      expect(
        (await push(
          edit('reorder_exercises', 4, {
            'exercise_ids': [secondId, firstId],
          }),
        ))['status'],
        'accepted',
      );
      expect(
        (await push(
          edit('substitute_exercise', 5, {
            'exercise_id': firstId,
            'exercise': replacement,
            'reason': 'Equipment unavailable',
          }),
        ))['status'],
        'accepted',
      );
      expect(
        (await push(
          edit('skip_exercise', 6, {'exercise_id': secondId}),
        ))['status'],
        'accepted',
      );

      for (final old in [1, 3]) {
        final pull = await request('/v$old/sync/pull');
        expect(pull.status, 426);
        expect(pull.data['detail'], {'code': 'upgrade_required'});
        final bootstrap = await request(
          '/v$old/sync/bootstrap',
          body: {'installation_id': seed['installation_id']},
        );
        expect(bootstrap.status, 426);
      }

      final pulled = await request('/v5/sync/pull');
      expect(pulled.status, 200);
      Json? folded;
      for (final change in PullResponse5Dto.fromJson(
        pulled.data,
      ).changes.cast<Json>()) {
        folded = applyRemoteOperation(
          folded,
          change['operation'] as Json,
          transportSchemas,
          revision: change['revision'] as int,
        );
      }
      expect(folded!['revision'], 7);
      expect(
        allSets(folded)
            .where((set) => set['observation'] != null)
            .single['set_id'],
        first['sets'][0]['set_id'],
      );
      final result = await request(
        '/v5/sync/bootstrap',
        body: {'installation_id': seed['installation_id']},
      );
      expect(result.status, 200);
      final manifest = BootstrapManifest5Dto.fromJson(result.data);
      final page = await request(
        '/v5/sync/bootstrap/pages/0',
        query: {'token': manifest.token},
      );
      expect(page.status, 200);
      final snapshot =
          SnapshotPage5Dto.fromJson(page.data).roots.single as Json;
      Json normalize(Json root) {
        final state = contractDefaults(
          root,
          transportSchemas['RootProjection5'] as Json,
          transportSchemas,
        ) as Json;
        for (final set in allSets(state)) {
          // Historical readers treat omission and null as the same value.
          (set['observation'] as Json?)?.putIfAbsent(
            'correction_reason',
            () => null,
          );
        }
        return state;
      }

      expect(normalize(snapshot), normalize(folded));

      final copyId = uuid.v4();
      final local = copyJson(folded);
      (local['exercises'] as List).removeAt(0);
      final decision = <String, dynamic>{
        'command': 'keep_local_with_backup',
        'mutation_id': uuid.v4(),
        'expected_revision': 7,
        'expected_generation': manifest.generation,
        'copied_workout_id': copyId,
        'confirmed': true,
        'local': local,
      };
      validateTransport('ReplaceWorkoutStructure', decision);
      Future<SaveBothAcceptedResultDto> keepLocal() async {
        final response = await request(
          '/v5/sync/workout-resolution',
          body: decision,
        );
        expect(response.status, 200);
        return SaveBothAcceptedResultDto.fromJson(response.data);
      }

      final accepted = await keepLocal();
      expect(accepted.copiedWorkoutId, copyId);
      expect(accepted.acceptedRevision, 8);
      expect((await keepLocal()).status, 'duplicate');

      final refreshed = await request(
        '/v5/sync/bootstrap',
        body: {'installation_id': seed['installation_id']},
      );
      final refreshedManifest = BootstrapManifest5Dto.fromJson(refreshed.data);
      final refreshedPage = await request(
        '/v5/sync/bootstrap/pages/0',
        query: {'token': refreshedManifest.token},
      );
      final roots = SnapshotPage5Dto.fromJson(refreshedPage.data).roots
          .cast<Json>();
      expect(roots, hasLength(2));
      expect(
        normalize(
          roots.singleWhere((workout) => workout['aggregate_id'] == root),
        ),
        normalize({...local, 'revision': 8}),
      );
      final retained = roots.singleWhere(
        (workout) => workout['aggregate_id'] == copyId,
      );
      final retainedExercises = (retained['exercises'] as List).cast<Json>();
      expect(retainedExercises, hasLength(3));
      expect(retainedExercises[1]['session_exercise_id'], isNot(firstId));
      expect(
        retainedExercises[2]['replaces_exercise_id'],
        retainedExercises[1]['session_exercise_id'],
      );
      final retainedObservation =
          allSets(
                retained,
              ).singleWhere((set) => set['observation'] != null)['observation']
              as Json;
      expect(retainedObservation['actual']['reps'], 5);
      expect(
        retainedObservation['session_exercise_id'],
        retainedExercises[1]['session_exercise_id'],
      );

      final owner = manifest.ownerId;
      final directory = await Directory.systemTemp.createTemp(
        'structural-edit-',
      );
      addTearDown(
        () => deleteOwnedTemporaryDirectory(directory, 'structural-edit-'),
      );
      final file = File('${directory.path}/workouts.sqlite');
      var db = TrainingDatabase.open(file);
      var repository = WorkoutRepository(db, owner);
      await repository.initialize();
      final dropping = _DropStructuralAcknowledgement(base, () async => token);
      addTearDown(dropping.close);
      var coordinator = SyncCoordinator(repository, dropping);
      addTearDown(() async {
        await coordinator.close();
        repository.dispose();
        await db.close();
      });
      await coordinator.synchronize(force: true);
      expect(coordinator.status.code, isNull);
      final onDevice = (await repository.workout(root))!;
      expect(onDevice['revision'], 8);
      final target = (onDevice['exercises'] as List).last as Json;
      final setId = target['sets'][0]['set_id'] as String;
      expect(
        await repository.commit(root, 'record_set', {
          'session_exercise_id': target['session_exercise_id'],
          'set_id': setId,
          'execution_status': 'completed',
          'actual': {
            'load': {
              'value': '55',
              'unit': 'kg',
              'basis': target['loading_basis'],
            },
            'reps': 6,
            'rep_convention': target['rep_convention'],
          },
          'completion_seq': 2,
          'order_source': 'logged',
        }),
        true,
      );
      final draftId = target['sets'][1]['set_id'] as String;
      await repository.saveDraft(draftId, {'reps': '7'});
      expect(
        (await push(
          edit('add_exercise', 8, {'exercise': exercise()}),
        ))['status'],
        'accepted',
      );
      await coordinator.synchronize(force: true);
      expect(coordinator.status.code, isNull);
      final review = (await repository.workoutConflictReview(root))!;
      expect(review.cloudRevision, 9);
      expect(review.hasStructuralDifference, true);

      coordinator.foreground(false);
      await repository.queueConfirmedStructuralKeepLocal(review);
      final queued = (await repository.pendingWorkoutResolutions()).single;
      expect(dropping.bodies, isEmpty);
      final queue = jsonDecode(queued) as Json;
      await coordinator.close();
      repository.dispose();
      await db.close();
      db = TrainingDatabase.open(file);
      repository = WorkoutRepository(db, owner);
      await repository.initialize();
      coordinator = SyncCoordinator(repository, dropping);
      expect((await repository.pendingWorkoutResolutions()).single, queued);
      await coordinator.synchronize(force: true);
      expect((await repository.pendingWorkoutResolutions()).single, queued);
      expect((await repository.workout(root))!['conflict'], true);

      await coordinator.synchronize(force: true);
      expect(coordinator.status.code, isNull);
      expect(dropping.bodies, [queued, queued]);
      expect(await repository.pendingWorkoutResolutions(), isEmpty);
      expect(await repository.workoutConflictReview(root), isNull);
      expect(await repository.draft(draftId), {'reps': '7'});
      final resolved = (await repository.workout(root))!;
      expect(resolved['revision'], 10);
      expect((resolved['exercises'] as List), hasLength(2));
      final cloudCopy = (await repository.workout(
        queue['copied_workout_id'] as String,
      ))!;
      expect((cloudCopy['exercises'] as List), hasLength(3));
      expect(await repository.workouts(), hasLength(3));

      final latestExercise = resolved['exercises'].last as Json;
      final present = latestExercise['sets'][0]['observation'] as Json;
      Json correction(int reps) =>
          {
              ...present,
              'actual': {...present['actual'] as Json, 'reps': reps},
              'correction_reason': 'Reviewed set',
            }
            ..remove('occurred_at')
            ..remove('recorded_at');
      await repository.correctReviewedSet(root, correction(8), present);
      expect(
        (await push(edit('correct_set', 10, correction(9))))['status'],
        'accepted',
      );
      await coordinator.synchronize(force: true);
      final ordinary = (await repository.workoutConflictReview(root))!;
      expect(ordinary.hasStructuralDifference, false);
      await repository.queueKeepLocal(ordinary, contract5: true);
      final sameShape = (await repository.pendingWorkoutResolutions()).single;
      await coordinator.synchronize(force: true);
      expect(coordinator.status.code, isNull);
      expect(dropping.bodies.last, sameShape);
      expect(await repository.workoutConflictReview(root), isNull);
      expect(
        (await repository.workout(
          root,
        ))!['exercises'].last['sets'][0]['observation']['actual']['reps'],
        8,
      );
    },
    skip: endpoint == null,
  );

  test(
    'offline active workout commands converge on a second Flutter client',
    () async {
      final base = Uri.parse(endpoint!);
      final token = env['DM_SYNC_TOKEN_B']!;
      final channel = HttpSyncTransport(
        base,
        () async => token,
        allowLoopbackHttp: true,
        structuralWorkoutSyncEnabled: true,
      );
      addTearDown(channel.close);
      final owner = (await channel.initializeAccount()).ownerId;
      final directory = await Directory.systemTemp.createTemp('active-edit-');
      addTearDown(
        () => deleteOwnedTemporaryDirectory(directory, 'active-edit-'),
      );
      final file = File('${directory.path}/workouts.sqlite');
      var db = TrainingDatabase.open(file);
      var local = WorkoutRepository(db, owner);
      await local.initialize();
      var sync = SyncCoordinator(local, channel)..foreground(false);
      addTearDown(() async {
        await sync.close();
        local.dispose();
        await db.close();
      });

      final id = await local.startEmptyWorkout();
      final frozen = (await local.prepareHead(id))!;
      expect((jsonDecode(frozen) as Json)['payload']['exercises'], isEmpty);
      final bench = curatedExercises.first;
      final a = bench.prescription(local.newId);
      final b = bench.prescription(local.newId);
      Future<void> edit(String command, Json payload) async {
        final state = (await local.workout(id))!;
        await local.editActiveWorkout(
          id,
          state['local_seq'] as int,
          command,
          payload,
        );
      }

      await edit('add_exercise', {'exercise': a});
      await edit('add_exercise', {'exercise': b});
      final aId = a['session_exercise_id'];
      final bId = b['session_exercise_id'];
      await edit('reorder_exercises', {
        'exercise_ids': [bId, aId],
      });
      await edit('skip_exercise', {'exercise_id': bId});
      await edit('substitute_exercise', {
        'exercise_id': aId,
        'exercise': curatedExercises[1].prescription(local.newId),
        'reason': 'Equipment unavailable',
      });
      expect(await local.pendingCount(), 6);
      await sync.close();
      local.dispose();
      await db.close();

      db = TrainingDatabase.open(file);
      local = WorkoutRepository(db, owner);
      await local.initialize();
      sync = SyncCoordinator(local, channel);
      expect(await local.prepareHead(id), frozen);
      await sync.synchronize(force: true);
      expect(sync.status.code, isNull);
      expect(await local.pendingCount(), 0);
      final first = (await local.workout(id))!;
      expect(first['revision'], 6);

      final peerDb = TrainingDatabase.open(
        File('${directory.path}/peer.sqlite'),
      );
      final peer = WorkoutRepository(peerDb, owner);
      final peerSync = SyncCoordinator(peer, channel);
      addTearDown(() async {
        await peerSync.close();
        peer.dispose();
        await peerDb.close();
      });
      await peer.initialize();
      await peerSync.synchronize(force: true);
      expect(peerSync.status.code, isNull);
      final second = (await peer.workout(id))!;
      expect(
        _withoutOptionalNulls(second['exercises']),
        _withoutOptionalNulls(first['exercises']),
      );
      expect(
        allSets(second).every((item) => item['observation'] == null),
        true,
      );
      expect(second['exercises'][2]['replaces_exercise_id'], aId);

      final extra = bench.prescription(local.newId);
      await edit('reorder_exercises', {
        'exercise_ids': [
          aId,
          bId,
          first['exercises'][2]['session_exercise_id'],
        ],
      });
      final pending = (await local.workout(id))!;
      await peer.editActiveWorkout(
        id,
        second['local_seq'] as int,
        'add_exercise',
        {'exercise': extra},
      );
      await peerSync.synchronize(force: true);
      await sync.synchronize(force: true);
      final review = (await local.workoutConflictReview(id))!;
      expect(review.cloudRevision, 7);
      expect(review.local['exercises'], pending['exercises']);
      expect(
        review.cloud!['exercises'].last['session_exercise_id'],
        extra['session_exercise_id'],
      );
      expect(await local.pendingCount(), 1);
    },
    skip: endpoint == null,
  );
}
