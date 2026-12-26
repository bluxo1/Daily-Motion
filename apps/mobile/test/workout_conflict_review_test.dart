import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/home_screen.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/sync/coordinator.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show recordPayload;
import 'support/sync_server.dart';

void main() {
  for (final saveBoth in [false, true]) {
    testWidgets(
      'History conflict review confirms ${saveBoth ? 'Save both' : 'Keep remote'} offline',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 800);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final localDb = TrainingDatabase(NativeDatabase.memory());
        final cloudDb = TrainingDatabase(NativeDatabase.memory());
        final local = WorkoutRepository(localDb, testOwner);
        final peer = WorkoutRepository(cloudDb, testOwner);
        final server = SyncServer();
        final localSync = SyncCoordinator(local, server);
        final peerSync = SyncCoordinator(peer, server);
        final container = ProviderContainer(
          overrides: [repositoryProvider.overrideWithValue(local)],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
          await localSync.close();
          await peerSync.close();
          local.dispose();
          peer.dispose();
          await localDb.close();
          await cloudDb.close();
        });
        await local.initialize();
        await peer.initialize();
        final id = await local.startFoundationWorkout();
        await local.commit(
          id,
          'record_set',
          recordPayload((await local.workout(id))!),
        );
        await local.commit(id, 'complete_session', {});
        await localSync.synchronize();
        await peerSync.synchronize();

        Future<void> correct(
          WorkoutRepository repository,
          int reps,
          String reason,
        ) async {
          final workout = (await repository.workout(id))!;
          final original = allSets(workout).first['observation'] as Json;
          await repository.correctReviewedSet(id, {
            ...recordPayload(workout, reps: reps),
            'completion_seq': original['completion_seq'],
            'correction_reason': reason,
          }, original);
        }

        await correct(local, 7, 'Saved on this phone');
        await correct(peer, 9, 'Saved on the other phone');
        await peerSync.synchronize();
        await localSync.synchronize();
        final before = await local.workout(id);
        final count = await local.pendingCount();
        expect(before?['conflict'], true);
        expect(count, 1);
        final requests = server.pushed.length;

        await container.read(workoutsProvider.future);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('History'));
        await tester.pumpAndSettle();
        final historyRow = find.byKey(ValueKey('history-$id'));
        expect(
          find.descendant(
            of: historyRow,
            matching: find.textContaining('sync needs review'),
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(historyRow);
        await tester.pumpAndSettle();
        await tester.tap(historyRow);
        await tester.pumpAndSettle();
        final review = find.text('Review sync conflict');
        await tester.scrollUntilVisible(
          review,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(review);
        await tester.pumpAndSettle();
        expect(find.text('Workout sync conflict'), findsOneWidget);
        final otherVersion = find.textContaining(
          '9 reps · corrected: Saved on the other phone',
        );
        await tester.scrollUntilVisible(
          otherVersion,
          180,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        expect(otherVersion.hitTestable(), findsOneWidget);
        expect(
          find.textContaining('7 reps · corrected: Saved on this phone'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        expect(await local.workout(id), before);
        expect(await local.pendingCount(), count);
        expect(server.pushed, hasLength(requests));

        final keep = find.text(
          saveBoth ? 'Save both versions' : 'Keep remote version',
        );
        await tester.scrollUntilVisible(
          keep,
          -180,
          scrollable: find.byType(Scrollable),
        );
        await tester.pumpAndSettle();
        await Scrollable.ensureVisible(tester.element(keep), alignment: 0.5);
        await tester.pumpAndSettle();
        expect(keep.hitTestable(), findsOneWidget);
        await tester.tap(keep);
        await tester.pumpAndSettle();
        expect(
          find.text(saveBoth ? 'Save both versions?' : 'Keep remote version?'),
          findsOneWidget,
        );
        expect(await local.pendingWorkoutResolutions(), isEmpty);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(await local.pendingWorkoutResolutions(), isEmpty);
        await tester.tap(keep);
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(
            saveBoth ? 'Save separate workout' : 'Replace local changes',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            saveBoth ? 'Save both is queued.' : 'Keep remote is queued.',
          ),
          findsOneWidget,
        );
        expect(await local.workout(id), before);
        expect(await local.pendingWorkoutResolutions(), hasLength(1));
        expect((await local.workout(id))?['conflict'], true);
        expect(tester.takeException(), isNull);
        expect(server.pushed, hasLength(requests));

        await local.disableRemoteAccount();
        await container.read(workoutsProvider.notifier).refresh();
        await tester.pumpAndSettle();
        expect(otherVersion, findsNothing);
        expect(find.textContaining('Saved on this phone'), findsNothing);
        expect(find.text('The conflict could not be loaded.'), findsOneWidget);
      },
    );
  }
}
