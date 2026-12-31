import 'dart:convert';
import 'dart:io';

import 'package:daily_motion/domain/routine.dart';
import 'package:daily_motion/data/database.dart';
import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/contract_validation.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show owner;
import 'support/owned_fixture.dart';

void main() {
  final fixture = jsonDecode(
    File('../../contracts/fixtures/measured_routine_targets.json')
        .readAsStringSync(),
  ) as Json;

  test('measured routine contract preserves original targets and rejects legacy readers', () {
    final original = fixture['prescription'] as Json;
    final routine = RoutinePlan.fromJson(original);
    expect(routine.startCommand, 'create_measured_session');
    expect(routine.json, original);
    expect(
      () => validateTransport('RoutinePrescription7', original),
      throwsA(isA<ContractViolation>()),
    );
    for (final target
        in (fixture['invalid_hold_targets'] as List).cast<Json>()) {
      final invalid = copyJson(original);
      invalid['exercises'][0]['sets'][0]['planned'] = {
        'rest_seconds': 90,
        ...target,
      };
      expect(
        () => RoutinePlan.fromJson(invalid),
        throwsA(isA<WorkoutValidation>()),
      );
    }
  });

  test('offline measured plans keep their targets and frozen commands after SQLite reopen', () async {
    final directory = await Directory.systemTemp.createTemp(
      'measured-routine-store-',
    );
    addTearDown(
      () => deleteOwnedTemporaryDirectory(directory, 'measured-routine-store-'),
    );
    final file = File('${directory.path}/routine.sqlite');
    var database = TrainingDatabase.open(file);
    var repository = WorkoutRepository(database, owner);
    addTearDown(() async {
      repository.dispose();
      await database.close();
    });
    await repository.initialize();
    final plan = RoutinePlan.fromJson(fixture['prescription'] as Json);
    final routine = repository.newId();
    await repository.saveRoutine(id: routine, expectedRevision: 0, plan: plan);
    final saved = (await repository.routines()).single;
    final session = await repository.startRoutine(
      routineId: saved.id,
      templateId: saved.templateId,
      attemptId: repository.newId(),
      timezone: 'UTC',
    );
    expect(
      await repository.prepareRoutineHead(routine, supersets: true),
      isNull,
    );
    expect(await repository.prepareHead(session, supersets: true), isNull);
    final routineBytes = await repository.prepareRoutineHead(
      routine,
      supersets: true,
      measuredTargets: true,
    );
    final workoutBytes = await repository.prepareHead(
      session,
      supersets: true,
      measuredTargets: true,
    );
    expect(routineBytes, contains('"0.750"'));
    expect(workoutBytes, contains('"create_measured_session"'));

    repository.dispose();
    await database.close();
    database = TrainingDatabase.open(file);
    repository = WorkoutRepository(database, owner);
    await repository.initialize();
    expect((await repository.routines()).single.plan.json, plan.json);
    final workout = (await repository.workout(session))!;
    expect(workout['timezone'], 'UTC');
    expect(allSets(workout).first['planned']['duration'], {
      'value': '0.750',
      'unit': 'min',
    });
    expect(allSets(workout).every((set) => set['observation'] == null), isTrue);
    expect(
      await repository.prepareRoutineHead(routine, supersets: true),
      isNull,
    );
    expect(await repository.prepareHead(session, supersets: true), isNull);
    expect(
      await repository.prepareRoutineHead(
        routine,
        supersets: true,
        measuredTargets: true,
      ),
      routineBytes,
    );
    expect(
      await repository.prepareHead(
        session,
        supersets: true,
        measuredTargets: true,
      ),
      workoutBytes,
    );
  });

  test('remote replay preserves an ungrouped measured snapshot', () {
    final payload = copyJson(fixture['prescription'] as Json)
      ..remove('supersets');
    final source = {
      'aggregate_id': '10000000-0000-4000-8000-000000000105',
      'command': 'create_measured_session',
      'occurred_at': '2026-12-31T10:00:00Z',
      'payload': payload,
    };
    final installed = applyRemoteOperation(
      null,
      source,
      transportSchemas,
      revision: 1,
    )!;
    expect(installed.containsKey('supersets'), isFalse);
    expect(allSets(installed).first['planned']['duration'], {
      'value': '0.750',
      'unit': 'min',
    });
    expect(allSets(installed).first['observation'], isNull);
  });
}
