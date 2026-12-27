import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/sync_provider.dart';
import 'package:daily_motion/features/workout_conflict_review.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/sync/contract_validation.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:daily_motion/sync/transport.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/sync_server.dart';

void main() {
  testWidgets(
    'structural Keep local confirms and preserves the offline workout',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final db = TrainingDatabase(NativeDatabase.memory());
      final local = WorkoutRepository(db, testOwner);
      final server = SyncServer();
      final initial = SyncCoordinator(local, server);
      final transport = HttpSyncTransport(
        Uri.parse('https://example.invalid'),
        () async => null,
        structuralWorkoutSyncEnabled: true,
      );
      final offline = SyncCoordinator(local, transport)..foreground(false);
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(local),
          syncCoordinatorProvider.overrideWithValue(offline),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await initial.close();
        await offline.close();
        transport.close();
        local.dispose();
        await db.close();
      });

      await local.initialize();
      final id = await local.startFoundationWorkout();
      await initial.synchronize();
      await local.commit(
        id,
        'record_set',
        recordPayload((await local.workout(id))!),
      );
      final old = (await local.workout(id))!;
      final cloud = copyJson(old)
        ..remove('local_seq')
        ..remove('conflict');
      cloud['exercises'] = [];
      cloud['revision'] = 2;
      await db.customStatement(
        'UPDATE shadows SET projection=?,revision=2 WHERE session_id=?',
        [canonicalJson(cloud), id],
      );
      await db.customStatement(
        'UPDATE sessions SET has_conflict=1 WHERE id=?',
        [id],
      );
      final before = (await local.workout(id))!;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: WorkoutConflictReviewScreen(sessionId: id, repository: local),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No exercises'), findsOneWidget);
      final action = find.text('Keep local version');
      await Scrollable.ensureVisible(tester.element(action), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(action.hitTestable(), findsOneWidget);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('Replace the cloud workout?'), findsOneWidget);
      expect(await local.pendingWorkoutResolutions(), isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await local.pendingWorkoutResolutions(), isEmpty);

      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep local and save cloud copy'));
      await tester.pumpAndSettle();
      final body = (await local.pendingWorkoutResolutions()).single;
      final command = jsonDecode(body) as Json;
      expect(command['confirmed'], true);
      expect(command['command'], 'keep_local_with_backup');
      expect(command['copied_workout_id'], isNot(id));
      expect(command['expected_revision'], 2);
      expect(await local.workout(id), before);
      expect(find.textContaining('Keep local is queued.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final meta = await local.syncMetadata();
      final copyId = command['copied_workout_id'] as String;
      final page = <String, dynamic>{
        'roots': [
          {...command['local'] as Json, 'revision': 3},
          {...cloud, 'aggregate_id': copyId, 'revision': 1},
        ],
        'routines': [],
        'retired_ids': [],
      };
      final context = {
        ...(await server.me()).json,
        'schema_version': 5,
        'position': 3,
        'minimum_position': 3,
      };
      await local.stageWorkoutEditBootstrap(
        BootstrapManifest5Dto.fromJson({
          'owner_id': testOwner,
          'schema_version': 5,
          'generation': command['expected_generation'],
          'erasure_epoch': meta['erasure_epoch'],
          'installation_id': meta['installation_id'],
          'token': 'reviewed-snapshot',
          'page_count': 1,
          'checksums': [
            sha256.convert(utf8.encode(canonicalJson(page))).toString(),
          ],
          'cursor': '3',
          'position': 3,
          'expires_at': DateTime.now()
              .toUtc()
              .add(const Duration(minutes: 1))
              .toIso8601String(),
        }),
      );
      await local.stageWorkoutEditPage(0, SnapshotPage5Dto.fromJson(page));
      await expectLater(
        local.activateWorkoutEditBootstrap(
          MeResponse5Dto.fromJson(context),
          resolutionBody: body,
          result: {
            'mutation_id': command['mutation_id'],
            'aggregate_id': id,
            'status': 'accepted',
            'accepted_revision': 3,
            'accepted_at': DateTime.now().toUtc().toIso8601String(),
            'copied_workout_id': id,
            'copied_revision': 1,
          },
        ),
        throwsA(isA<ContractViolation>()),
      );
      expect(await local.workout(copyId), isNull);
      expect((await local.syncMetadata())['position'], meta['position']);
      expect(await local.pendingWorkoutResolutions(), [body]);

      await local.acknowledgeWorkoutResolution(body, {
        'mutation_id': command['mutation_id'],
        'aggregate_id': id,
        'status': 'conflict',
        'expected_revision': 2,
        'current_revision': 3,
        'error': {'code': 'revision_conflict', 'retryable': false},
      });
      expect(await local.workout(id), before);
      expect(await local.pendingWorkoutResolutions(), isEmpty);
      expect(
        (await local.workoutConflictReview(id))!.resolutionError,
        'revision_conflict',
      );
    },
  );
}
