import 'package:daily_motion/domain/exercise_history.dart';
import 'package:daily_motion/domain/measured_progress.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:flutter_test/flutter_test.dart';

import 'exercise_history_test.dart' show exercise, workout;

Json measuredExercise({
  String kind = 'duration',
  String value = '45.000000',
  String unit = 's',
  String? load,
  String loadUnit = 'kg',
  String? elapsed,
  String side = 'both',
  String variant = 'measured',
  String name = 'Measured exercise',
  String status = 'completed',
  String setClass = 'working',
}) {
  final basis = load == null ? 'bodyweight_only' : 'per_implement';
  final source = exercise(
    variant: variant,
    name: name,
    basis: basis,
    side: side,
    status: status,
    setClass: setClass,
  )..['measurement_kind'] = kind;
  if (status != 'skipped' && status != 'unperformed') {
    source['sets'][0]['observation']['actual'] = {
      'load': load == null
          ? null
          : {'value': load, 'unit': loadUnit, 'basis': basis},
      kind: {'value': value, 'unit': unit},
      if (elapsed != null) 'duration': {'value': elapsed, 'unit': 's'},
    };
  }
  return source;
}

void main() {
  test(
    'holds preserve decimal values and rank only within the original unit',
    () {
      final hold = measuredExercise();
      final history = buildExerciseHistory([
        workout('later', [measuredExercise(value: '45')]),
        workout('earliest', [hold], date: '2026-10-24T12:00:00Z'),
        workout('minutes', [measuredExercise(value: '0.75', unit: 'min')]),
        workout('shorter', [measuredExercise(value: '44.999999')]),
      ]).byExercise[exerciseKey(hold)]!;
      final model = buildMeasuredProgress(history);
      expect(model.measurements.keys.map((key) => key.unit), ['s', 'min']);
      final seconds = model.measurements.keys.first;
      expect(
        model.window(MeasuredMetric.duration, comparison: seconds).total,
        3,
      );
      expect(
        model.window(MeasuredMetric.distance, comparison: seconds).total,
        0,
      );
      expect(model.repetitions, isEmpty);
      expect(model.records.highestLoads, isEmpty);
      final best = model.measurementRecords.first;
      expect(best.source.workoutId, 'earliest');
      expect(best.source.duration, (value: '45.000000', unit: 's'));
      expect(best.ties, 2);
      expect(model.measurementRecords.last.source.duration, (
        value: '0.75',
        unit: 'min',
      ));
    },
  );

  test('carries separate load values, load units, distance units and exercise identities', () {
    final carry = measuredExercise(
      kind: 'distance',
      unit: 'm',
      load: '20.0',
      elapsed: '18.50',
    );
    final history = buildExerciseHistory([
      workout('first', [carry]),
      workout('equal-load', [
        measuredExercise(
          kind: 'distance',
          unit: 'm',
          load: '20',
          value: '50',
          name: 'Renamed exercise',
        ),
      ]),
      workout('other-load', [
        measuredExercise(kind: 'distance', unit: 'm', load: '20.000001'),
      ]),
      workout('pounds', [
        measuredExercise(
          kind: 'distance',
          unit: 'm',
          load: '20',
          loadUnit: 'lb',
        ),
      ]),
      workout('kilometres', [
        measuredExercise(
          kind: 'distance',
          unit: 'km',
          load: '20',
          value: '0.05',
        ),
      ]),
      workout('left', [
        measuredExercise(kind: 'distance', unit: 'm', load: '20', side: 'left'),
      ]),
      workout('other-variant', [
        measuredExercise(
          kind: 'distance',
          unit: 'm',
          load: '20',
          variant: 'other',
        ),
      ]),
      workout('other-kind', [measuredExercise(load: '20')]),
      workout('repetition-work', [
        exercise(variant: 'measured', basis: 'per_implement', load: '20'),
      ]),
    ]).byExercise[exerciseKey(carry)]!;
    final model = buildMeasuredProgress(history);
    expect(model.measurements.values.map((points) => points.length), [
      2,
      1,
      1,
      1,
    ]);
    final metres = model.measurements.keys.first;
    final window = model.window(MeasuredMetric.distance, comparison: metres);
    expect(window.points.map((point) => point.distance!.value), [
      '50',
      '45.000000',
    ]);
    expect(window.points.last.duration, (value: '18.50', unit: 's'));
    expect(
      model.measurementRecords.first.source.exerciseName,
      'Renamed exercise',
    );
    expect(model.measurementRecords.first.source.workoutId, 'equal-load');
    expect(window.coordinates.map((point) => point.y), [1, 0]);
  });

  test('only valid effective completed working sets contribute', () {
    final hold = measuredExercise();
    final sources = [
      workout('eligible', [hold]),
      workout('abandoned', [
        measuredExercise(value: '150'),
      ], status: 'abandoned'),
      workout('active', [measuredExercise(value: '151')], status: 'active'),
      workout('warmup', [measuredExercise(value: '152', setClass: 'warmup')]),
      for (final status in ['failed', 'partial', 'skipped', 'unperformed'])
        workout(status, [measuredExercise(value: '153', status: status)]),
      workout('wrong-unit', [measuredExercise(unit: 'km')]),
      workout('invalid-zero', [measuredExercise(value: '0')]),
    ];
    final history = buildExerciseHistory(sources)
        .byExercise[exerciseKey(hold)]!;
    final model = buildMeasuredProgress(history);
    expect(model.unsupported, 2);
    expect(model.measurements.values.single.single.workoutId, 'eligible');
    expect(model.measurementRecords.single.source.workoutId, 'eligible');
  });
}
