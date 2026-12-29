import 'dart:io';

import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/routine.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/superset_editor.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import 'repository_test.dart' show fixture, owner, recordPayload;
import 'support/catalog_ui.dart';
import 'support/owned_fixture.dart';

RoutinePlan groupedPlan() {
  final payload = fixture()['payload'] as Json;
  final exercises = (payload['exercises'] as List).cast<Json>();
  final second = copyJson(exercises.first)
    ..['session_exercise_id'] = const Uuid().v4()
    ..['name'] = 'Second exercise';
  for (final item in (second['sets'] as List).cast<Json>()) {
    item['set_id'] = const Uuid().v4();
  }
  exercises.add(second);
  return RoutinePlan.fromJson({
    ...payload,
    'supersets': [
      {
        'exercise_ids': [for (final e in exercises) e['session_exercise_id']],
        'rest_seconds': 75,
      },
    ],
  });
}

Json recordGroupMember(
  Json workout,
  int exerciseIndex, {
  int ordinal = 0,
  String status = 'completed',
}) => recordPayload(
  {
    ...workout,
    'exercises': [
      (workout['exercises'] as List)[exerciseIndex],
      for (final (index, exercise) in (workout['exercises'] as List).indexed)
        if (index != exerciseIndex) exercise,
    ],
  },
  index: ordinal,
  status: status,
);

void main() {
  test('grouped routine creates an independent session, preserving frozen work and draft across restart', () async {
    final directory = await Directory.systemTemp.createTemp(
      'superset-restart-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'superset-restart-'),
    );
    final file = File('${directory.path}/owner.sqlite');
    final db = TrainingDatabase.open(file);
    final repo = WorkoutRepository(db, owner);
    await repo.initialize();
    final plan = groupedPlan();
    final routine = await repo.saveRoutine(
      id: repo.newId(),
      expectedRevision: 0,
      plan: plan,
    );
    final id = await repo.startRoutine(
      routineId: routine.id,
      templateId: routine.templateId,
      attemptId: repo.newId(),
      timezone: 'UTC',
    );
    final started = (await repo.workout(id))!;
    final group = workoutSupersets(started).single;
    expect(group['exercise_ids'], [
      for (final exercise in started['exercises'] as List)
        exercise['session_exercise_id'],
    ]);
    expect(group['exercise_ids'], isNot(plan.supersets.single['exercise_ids']));
    final frozen = await repo.prepareHead(id, supersets: true);
    expect(frozen, contains('"command":"create_grouped_session"'));
    expect(await repo.prepareHead(id), isNull);
    await repo.saveRoutine(
      id: routine.id,
      expectedRevision: 1,
      plan: RoutinePlan(name: plan.name, exercises: plan.exercises),
    );
    final draftId =
        (started['exercises'][1]['sets'] as List).first['set_id'] as String;
    await repo.saveDraft(draftId, {'reps': '8'});
    expect(
      await repo.commit(id, 'record_set', recordGroupMember(started, 0)),
      isTrue,
    );
    expect(await repo.timerDeadline(id), isNull);
    repo.dispose();
    await db.close();
    final reopenedDb = TrainingDatabase.open(file);
    final reopened = WorkoutRepository(reopenedDb, owner);
    addTearDown(() async {
      reopened.dispose();
      await reopenedDb.close();
    });
    await reopened.initialize();
    expect(await reopened.prepareHead(id, supersets: true), frozen);
    expect(await reopened.draft(draftId), {'reps': '8'});
    final state = (await reopened.workout(id))!;
    expect(workoutSupersets(state).single, group);
    final next = nextSupersetSet(
      group,
      (state['exercises'] as List).cast<Json>(),
    );
    expect(next!.item['set_id'], draftId);
    expect(next.round, 1);
    await reopened.commit(id, 'record_set', recordGroupMember(state, 1));
    expect(await reopened.timerDeadline(id), isNotNull);
    final recorded = (await reopened.workout(id))!;
    await reopened.editWorkoutSupersets(id, recorded['local_seq'] as int, []);
    final edited = (await reopened.workout(id))!;
    expect(workoutSupersets(edited), isEmpty);
    expect(allSets(edited).toList(), allSets(recorded).toList());
  });

  test('skipped and out-of-order sets do not start round rest', () {
    final grouped = groupedPlan().json;
    final op = fixture()
      ..['command'] = 'create_grouped_session'
      ..['payload'] = grouped;
    final first = applyOperation(null, op)!;
    final group = workoutSupersets(first).single;
    Json log(
      Json state,
      int exercise,
      int ordinal, {
      String status = 'completed',
    }) => applyOperation(state, {
      ...op,
      'command': 'record_set',
      'payload': recordGroupMember(
        state,
        exercise,
        ordinal: ordinal,
        status: status,
      ),
    })!;
    var state = log(first, 1, 0);
    expect(
      restAfterRecord(
        state,
        (state['exercises'][1]['sets'] as List).first['observation'] as Json,
      ),
      isNull,
    );
    state = log(state, 0, 0);
    expect(
      restAfterRecord(
        state,
        (state['exercises'][0]['sets'] as List).first['observation'] as Json,
      ),
      isNull,
    );
    state = log(state, 0, 1, status: 'skipped');
    state = log(state, 1, 1);
    expect(
      restAfterRecord(
        state,
        state['exercises'][1]['sets'][1]['observation'] as Json,
      ),
      isNull,
    );
    expect(
      nextSupersetSet(group, (state['exercises'] as List).cast<Json>())?.round,
      3,
    );
  });

  testWidgets(
    'group editor supports ordering, rest and removal with enlarged text',
    (tester) async {
      tester.view.physicalSize = const Size(345, 620);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final plan = groupedPlan();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: SupersetEditor(
            exercises: plan.exercises,
            groups: plan.supersets,
          ),
        ),
      );
      Future<void> tapVisible(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Finder button(String label) => find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == label,
      );
      await tapVisible(button('Edit superset 1'));
      await tester.pumpAndSettle();
      await tapVisible(button('Move Second exercise (exercise 2) earlier'));
      await tester.pumpAndSettle();
      final save = find.text('Save superset');
      await tester.scrollUntilVisible(
        save,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Second exercise (exercise 2) →'),
        findsOneWidget,
      );
      await tapVisible(button('Remove superset 1'));
      await tester.pumpAndSettle();
      expect(find.textContaining('seconds of round rest'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'narrow workout opens the group set editor with scrollable controls',
    (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = TrainingDatabase(NativeDatabase.memory());
      final repo = WorkoutRepository(db, owner);
      addTearDown(() async {
        repo.dispose();
        await db.close();
      });
      await repo.initialize();
      final plan = groupedPlan();
      final id = repo.newId();
      await repo.commit(id, 'create_grouped_session', plan.json);
      final scope = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(scope.dispose);
      await scope.read(workoutsProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: MaterialApp(home: WorkoutScreen(sessionId: id)),
        ),
      );
      await tester.pumpAndSettle();
      final next = find.text('Round 1 · Log ${plan.exercises.first['name']}');
      await revealCatalog(tester, next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      final action = find.text('Record set');
      await tester.dragUntilVisible(
        action,
        find.byType(SingleChildScrollView).last,
        const Offset(0, -220),
      );
      expect(action.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
