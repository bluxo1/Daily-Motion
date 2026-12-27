import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/sync/contract_validation.dart';
import 'package:daily_motion/sync/transport_contract.dart';
import 'package:flutter_test/flutter_test.dart';

import 'repository_test.dart' show fixture;

void main() {
  test('canonical UTF-8 serialization matches the Python command fixture', () {
    final digest = sha256
        .convert(utf8.encode(canonicalJson(fixture())))
        .toString();
    expect(
      digest,
      File('../../contracts/fixtures/workout.sha256').readAsStringSync().trim(),
    );
    validateEnvelope(fixture());
  });
  test(
    'pound conversion is decimal-safe and preserves original quantities',
    () {
      expect(canonicalKilograms('100', 'lb'), '45.359237');
      expect(canonicalKilograms('0', 'lb'), '0');
      expect(canonicalKilograms('2.5', 'lb'), '1.133980925');
      expect(canonicalKilograms('60.00', 'kg'), '60.00');
    },
  );

  test('shared fixture starts with unperformed suggestions', () {
    final state = applyOperation(null, fixture())!;
    expect(allSets(state).every((s) => s['observation'] == null), isTrue);
    expect(completionSequence(state), 0);
  });

  test('empty creation is explicit and cannot complete without an attempt', () {
    final operation = fixture();
    (operation['payload'] as Json)['exercises'] = [];
    expect(
      () => validateTransport('Operation', operation),
      throwsA(isA<ContractViolation>()),
    );
    operation['command'] = 'create_empty_session';
    validateTransport('EditWorkoutOperation', operation);
    final empty = applyOperation(null, operation, revision: 1)!;
    expect(empty['exercises'], isEmpty);
    final finish = {
      ...operation,
      'expected_revision': 1,
      'payload': <String, dynamic>{},
    };
    expect(
      () => applyOperation(empty, {...finish, 'command': 'complete_session'}),
      throwsA(isA<WorkoutValidation>()),
    );
    expect(
      applyOperation(empty, {
        ...finish,
        'command': 'abandon_session',
      })!['status'],
      'abandoned',
    );
    expect(empty['status'], 'active');
  });

  test('zero and missing effort retain their meanings', () {
    final exercise = {
      'loading_basis': 'total_external',
      'rep_convention': 'bilateral',
    };
    final observation = {
      'execution_status': 'failed',
      'actual': {
        'load': {'value': '0', 'unit': 'kg', 'basis': 'total_external'},
        'reps': 0,
        'rep_convention': 'bilateral',
        'effort': {'scale': 'rir', 'value': '0', 'source': 'self_reported'},
      },
    };
    validateObservation(observation, exercise);
    observation['execution_status'] = 'completed';
    expect(
      () => validateObservation(observation, exercise),
      throwsA(
        isA<WorkoutValidation>().having(
          (error) => error.field,
          'field',
          SetEntryField.reps,
        ),
      ),
    );
    observation['execution_status'] = 'skipped';
    expect(
      () => validateObservation(observation, exercise),
      throwsA(isA<WorkoutValidation>()),
    );
    validateObservation({
      'execution_status': 'skipped',
      'actual': null,
    }, exercise);
  });

  test(
    'correction reasons use the shared whitespace and code point limits',
    () {
      final invalidReason = throwsA(
        isA<WorkoutValidation>().having(
          (error) => error.field,
          'field',
          SetEntryField.reason,
        ),
      );
      expect(
        () => validateCorrectionReason(' \u0085\u00a0\u2007'),
        invalidReason,
      );
      final atLimit = '🤸' * correctionReasonLimit;
      validateCorrectionReason(atLimit);
      expect(() => validateCorrectionReason('${atLimit}x'), invalidReason);
    },
  );
}
