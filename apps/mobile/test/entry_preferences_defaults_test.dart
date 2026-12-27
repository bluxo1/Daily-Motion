import 'package:daily_motion/data/workout_repository.dart';
import 'package:daily_motion/domain/workout.dart';
import 'package:daily_motion/features/workout_controller.dart';
import 'package:daily_motion/features/workout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'account_preferences_test.dart' show preferences;
import 'entry_preferences_async_test.dart' show PreferenceBarrierDatabase;
import 'repository_test.dart' show owner, fixture;

void main() {
  for (final source in [
    'blank',
    'restored account',
    'prescription',
    'draft',
    'partial draft',
    'correction',
    'unavailable',
  ]) {
    testWidgets(
      'entry defaults honor $source without rewriting observations or inventing effort',
      (tester) async {
        final db = PreferenceBarrierDatabase();
        final repo = WorkoutRepository(db, owner);
        await repo.initialize();
        if (source == 'restored account') {
          await repo.installAccountPreferences(
            preferences(
              setup: 'complete',
              unit: 'lb',
              focus: 'strength',
              effort: 'rpe',
              revision: 1,
            ),
          );
        } else {
          await repo.saveLocalEntryPreferences(
            expectedRevision: 0,
            unit: 'lb',
            effortScale: 'rpe',
            focus: 'strength',
          );
        }
        final op = fixture();
        final id = op['aggregate_id'] as String;
        if (source != 'prescription' && source != 'correction') {
          op['payload']['exercises'][0]['sets'][0]['planned']['load'] = null;
        }
        await repo.commit(id, 'create_session', op['payload'] as Json);
        var state = (await repo.workout(id))!;
        if (source == 'draft') {
          await repo.saveDraft(allSets(state).first['set_id'] as String, {
            'unit': 'kg',
            'load': '0.000001',
            'reps': '7',
            'effort': '',
            'effort_scale': 'rir',
          });
        }
        if (source == 'partial draft') {
          await repo.saveDraft(allSets(state).first['set_id'] as String, {
            'load': '42',
            'effort': '2',
          });
        }
        if (source == 'correction') {
          final e = state['exercises'][0] as Json;
          final s = e['sets'][0] as Json;
          await repo.commit(id, 'record_set', {
            'session_exercise_id': e['session_exercise_id'],
            'set_id': s['set_id'],
            'execution_status': 'completed',
            'actual': {
              'load': {
                'value': '60.000001',
                'unit': 'kg',
                'basis': 'total_external',
              },
              'reps': 5,
              'rep_convention': 'bilateral',
              'effort': null,
            },
            'completion_seq': 1,
            'order_source': 'logged',
          });
          state = (await repo.workout(id))!;
        }
        final frozen = await repo.prepareHead(id);
        final before = canonicalJson(state);
        if (source == 'unavailable') db.failReads = true;
        final container = ProviderContainer(
          overrides: [repositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          container.dispose();
          repo.dispose();
          await db.close();
        });
        final e = state['exercises'][0] as Json;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SetEditor(
                    sessionId: id,
                    exercise: e,
                    item: e['sets'][0] as Json,
                    correction: source == 'correction',
                    onSaved: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final usePreferenceDefaults =
            source == 'blank' || source == 'restored account';
        final unit = usePreferenceDefaults ? 'lb' : 'kg';
        final load = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.labelText ?? '').startsWith('Load ($unit,'),
        );
        expect(load, findsOneWidget);
        final actualEffort = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.labelText == 'Actual effort (optional)',
        );
        final effortText = tester
            .widget<TextField>(actualEffort)
            .controller!
            .text;
        if (source == 'partial draft') {
          expect(tester.widget<TextField>(load).controller!.text, '42');
          expect(effortText, '2');
          expect(find.text('RPE · half steps 1–10'), findsNothing);
        } else {
          expect(effortText, isEmpty);
        }
        if (source == 'draft') {
          expect(tester.widget<TextField>(load).controller!.text, '0.000001');
        }
        if (source == 'correction') {
          expect(tester.widget<TextField>(load).controller!.text, '60.000001');
        }
        if (source == 'unavailable') {
          expect(
            find.textContaining('Entry preferences could not be loaded'),
            findsOneWidget,
          );
        }
        if (usePreferenceDefaults) {
          expect(find.text('RPE · half steps 1–10'), findsOneWidget);
          // An already open editor is not reactively relabelled by a new choice.
          await repo.saveLocalEntryPreferences(
            expectedRevision: source == 'blank' ? 1 : 0,
            unit: 'kg',
            effortScale: 'rir',
            focus: 'hypertrophy',
          );
          await tester.pumpAndSettle();
          expect(load, findsOneWidget);
        }
        expect(canonicalJson((await repo.workout(id))!), before);
        expect(await repo.prepareHead(id), frozen);
      },
    );
  }
}
