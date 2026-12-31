import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/workout.dart';
import '../domain/exercise_catalog.dart';
import '../domain/rest_timer.dart';
import '../data/workout_repository.dart';
import '../build_features.dart';
import 'privacy_actions.dart';
import 'workout_controller.dart';
import 'sync_provider.dart';
import 'workout_conflict_review.dart';
import 'workout_presentation.dart';
import 'exercise_progress.dart';
import 'exercise_catalog_screen.dart';
import 'substitution_reason_dialog.dart';
import 'add_workout_set_dialog.dart';
import 'workout_note_section.dart';
import 'superset_editor.dart';

AnimationStyle? _workoutModalAnimationStyle(BuildContext context) {
  // iOS reports Reduce Motion separately from Android's Remove animations.
  final accessibility = View.of(context)
      .platformDispatcher
      .accessibilityFeatures;
  return MediaQuery.disableAnimationsOf(context) || accessibility.reduceMotion
      ? AnimationStyle.noAnimation
      : null;
}

class WorkoutScreen extends ConsumerStatefulWidget {
  final String sessionId;
  const WorkoutScreen({super.key, required this.sessionId});
  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen>
    with WidgetsBindingObserver {
  RestDisplay? timerDisplay;
  Timer? ticker;
  var finishing = false;
  var correctionOpen = false;
  var editingExercises = false;
  var readingTimer = false;
  var timerReadAgain = false;
  var timerRevision = 0;
  var changingTimer = false;
  var suspended = false;

  Future<void> cancelTimer(RestTimerRevision expected) =>
      changeTimer((repository) async {
        if (await repository.cancelTimer(expected)) return null;
        return repository.restDisplay(expected.sessionId);
      }, 'Rest timer could not be cancelled. Retry.');

  Future<void> adjustTimer(RestTimerRevision expected, int seconds) =>
      changeTimer(
        (repository) =>
            repository.adjustTimer(expected, Duration(seconds: seconds)),
        'Rest timer could not be adjusted. Retry.',
      );

  Future<void> changeTimer(
    Future<RestDisplay?> Function(WorkoutRepository) action,
    String failureMessage,
  ) async {
    if (!mounted ||
        changingTimer ||
        finishing ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final target = ref.read(repositoryProvider);
    setState(() => changingTimer = true);
    try {
      final display = await action(target);
      if (!mounted || !identical(ref.read(repositoryProvider), target)) return;
      // Reads sampled before the change cannot restore obsolete timer state.
      timerRevision++;
      setState(() => timerDisplay = display);
      if (display != null) unawaited(restoreTimer());
    } catch (_) {
      if (mounted &&
          identical(ref.read(repositoryProvider), target) &&
          ModalRoute.of(context)?.isCurrent == true) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failureMessage)));
      }
    } finally {
      if (mounted) setState(() => changingTimer = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(restoreTimer());
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !suspended && timerDisplay != null) {
        unawaited(restoreTimer());
      }
    });
  }

  Future<void> restoreTimer() async {
    if (readingTimer) {
      timerReadAgain = true;
      return;
    }
    readingTimer = true;
    try {
      do {
        timerReadAgain = false;
        final target = ref.read(repositoryProvider);
        final revision = timerRevision;
        try {
          final value = await target.restDisplay(widget.sessionId);
          if (mounted &&
              revision == timerRevision &&
              identical(ref.read(repositoryProvider), target)) {
            setState(() => timerDisplay = value);
          }
        } catch (_) {
          if (mounted &&
              revision == timerRevision &&
              identical(ref.read(repositoryProvider), target)) {
            setState(() => timerDisplay = null);
          }
        }
      } while (mounted && timerReadAgain);
    } finally {
      readingTimer = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    suspended = state != AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) unawaited(restoreTimer());
  }

  @override
  void dispose() {
    ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> finish({bool abandon = false}) async {
    if (finishing || correctionOpen || editingExercises) return;
    final workoutRoute = ModalRoute.of(context);
    if (workoutRoute == null) return;

    setState(() => finishing = true);
    try {
      var decided = false;
      void decide(BuildContext dialogContext, bool result) {
        if (decided ||
            !dialogContext.mounted ||
            ModalRoute.of(dialogContext)?.isCurrent != true) {
          return;
        }
        decided = true;
        Navigator.of(dialogContext).pop(result);
      }

      final confirmed = await showDialog<bool>(
        context: context,
        animationStyle: _workoutModalAnimationStyle(context),
        builder: (context) => AlertDialog(
          title: Text(abandon ? 'Abandon workout?' : 'Finish workout?'),
          content: Text(
            abandon ? 'Recorded sets stay in history as an abandoned workout.' : 'Only recorded work is included. Draft sets stay unperformed.',
          ),
          actions: [
            TextButton(
              onPressed: () => decide(context, false),
              child: const Text('Continue training'),
            ),
            TextButton(
              onPressed: () => decide(context, true),
              child: Text(abandon ? 'Abandon' : 'Finish'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || !workoutRoute.isCurrent) return;
      await ref
          .read(workoutsProvider.notifier)
          .finish(widget.sessionId, abandon: abandon);
      // The save can finish after the user opens another screen.
      if (mounted && workoutRoute.isCurrent) workoutRoute.navigator!.pop();
    } catch (error) {
      if (mounted && workoutRoute.isCurrent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is WorkoutValidation ? error.message : 'Workout could not be saved. Your recorded work is retained; retry.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => finishing = false);
    }
  }

  Future<void> openSet(
    Json exercise,
    Json item, {
    bool correction = true,
  }) async {
    if (correctionOpen ||
        finishing ||
        editingExercises ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    correctionOpen = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        sheetAnimationStyle: _workoutModalAnimationStyle(context),
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        showDragHandle: false,
        builder: (sheetContext) {
          final editor = SetEditor(
            key: ValueKey(
              '${correction ? 'correct' : 'superset'}-${item['set_id']}',
            ),
            sessionId: widget.sessionId,
            exercise: exercise,
            item: item,
            correction: correction,
            onSaved: () {
              if (!sheetContext.mounted) return;
              final sheet = ModalRoute.of(sheetContext);
              if (sheet == null || !sheet.isActive) return;
              final navigator = sheet.navigator!;
              if (sheet.isCurrent) {
                navigator.pop();
              } else {
                navigator.removeRoute(sheet);
              }
            },
          );
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
            ),
            child: SafeArea(
              top: false,
              child: correction
                  ? editor
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: IconButton(
                              tooltip: 'Close set editor',
                              onPressed: () => Navigator.of(sheetContext).pop(),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                          editor,
                        ],
                      ),
                    ),
            ),
          );
        },
      );
    } finally {
      correctionOpen = false;
    }
  }

  Future<void> confirmUndoSet(Json exercise, Json item) async {
    if (correctionOpen ||
        finishing ||
        editingExercises ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final repository = ref.read(repositoryProvider);
    correctionOpen = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Undo recorded set?'),
          content: const Text(
            'The set will become unperformed and its result will be removed from your workout summary and progress.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Undo recorded set'),
            ),
          ],
        ),
      );
      if (confirmed != true ||
          !mounted ||
          !identical(repository, ref.read(repositoryProvider))) {
        return;
      }
      await ref
          .read(workoutsProvider.notifier)
          .undoRecordedSet(widget.sessionId, exercise, item);
      if (!mounted || !identical(repository, ref.read(repositoryProvider))) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Set marked unperformed')));
    } on WorkoutValidation catch (error) {
      if (mounted && identical(repository, ref.read(repositoryProvider))) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Exception {
      if (mounted && identical(repository, ref.read(repositoryProvider))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not undo the set. Try again.')),
        );
      }
    } finally {
      correctionOpen = false;
    }
  }

  Future<void> editSupersets(Json workout, List<Json> exercises) async {
    if (editingExercises || finishing || correctionOpen) return;
    final repository = ref.read(repositoryProvider);
    setState(() => editingExercises = true);
    try {
      final original = workoutSupersets(workout);
      final result = await Navigator.of(context).push<List<Json>>(
        MaterialPageRoute(
          builder: (_) =>
              SupersetEditor(exercises: exercises, groups: original),
        ),
      );
      if (!mounted ||
          !identical(ref.read(repositoryProvider), repository) ||
          result == null ||
          canonicalJson(result) == canonicalJson(original)) {
        return;
      }
      await repository.editWorkoutSupersets(
        widget.sessionId,
        workout['local_seq'] as int,
        result,
      );
      if (mounted && identical(ref.read(repositoryProvider), repository)) {
        ref.invalidate(workoutsProvider);
      }
    } catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure is WorkoutValidation
                ? failure.message
                : 'Could not save supersets.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => editingExercises = false);
    }
  }

  Future<void> editExercise(
    Json workout,
    String action, {
    Json? exercise,
    int? index,
  }) async {
    if (editingExercises ||
        finishing ||
        correctionOpen ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final repository = ref.read(repositoryProvider);
    final route = ModalRoute.of(context)!;
    bool stillHere() =>
        mounted &&
        route.isCurrent &&
        identical(ref.read(repositoryProvider), repository);
    setState(() => editingExercises = true);
    try {
      final controller = ref.read(workoutsProvider.notifier);
      if (action == 'discard') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            title: const Text('Discard empty workout?'),
            content: const Text(
              'You can discard it before sync prepares it for upload. Any private note for this workout will also be removed.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Discard'),
              ),
            ],
          ),
        );
        if (confirmed != true || !stillHere()) return;
        await controller.discardEmpty(workout);
        if (stillHere()) route.navigator!.pop();
        return;
      }

      final Json payload;
      final String command;
      if (action == 'add_set') {
        final selection =
            await showDialog<({String classification, String purpose})>(
              context: context,
              animationStyle: _workoutModalAnimationStyle(context),
              builder: (_) => AddWorkoutSetDialog(
                exerciseName: exercise!['name'] as String,
              ),
            );
        if (selection == null || !stillHere()) return;
        command = 'add_set';
        payload = {
          'exercise_id': exercise!['session_exercise_id'],
          'set': {
            'set_id': repository.newId(),
            'set_class': selection.classification,
            'set_purpose': selection.purpose,
            'planned': {'rest_seconds': 0},
          },
        };
      } else if (action == 'add' || action == 'substitute') {
        final choice = await Navigator.of(context).push<CatalogDefinition>(
          MaterialPageRoute(
            builder: (_) => ExerciseCatalogScreen(
              allowMeasurements: ref.read(measurementWorkoutEditingProvider),
            ),
          ),
        );
        if (choice == null || !mounted || !stillHere()) return;
        final selected = choice.prescription(
          repository.newId,
          plannedReps: null,
          restSeconds: 0,
        );
        if (action == 'substitute') {
          final reason = await showDialog<String>(
            context: context,
            builder: (_) => SubstitutionReasonDialog(
              original: exercise!['name'] as String,
              replacement: choice.name,
            ),
          );
          if (reason == null || !stillHere()) return;
          command = choice.measurementKind == null
              ? 'substitute_exercise'
              : 'substitute_measured_exercise';
          payload = {
            'exercise': selected,
            'exercise_id': exercise!['session_exercise_id'],
            'reason': reason,
          };
        } else {
          command = choice.measurementKind == null
              ? 'add_exercise'
              : 'add_measured_exercise';
          payload = {'exercise': selected};
        }
      } else if (action == 'skip') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            title: Text("Skip remaining sets for ${exercise!['name']}?"),
            content: const Text(
              'Recorded sets and drafts stay with this exercise.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Skip remaining sets'),
              ),
            ],
          ),
        );
        if (confirmed != true || !stillHere()) return;
        command = 'skip_exercise';
        payload = {'exercise_id': exercise!['session_exercise_id']};
      } else {
        final order = [
          for (final entry in workout['exercises'] as List)
            entry['session_exercise_id'] as String,
        ];
        final from = index!;
        final moved = order.removeAt(from);
        order.insert(from + (action == 'earlier' ? -1 : 1), moved);
        command = 'reorder_exercises';
        payload = {'exercise_ids': order};
      }
      if (stillHere()) {
        await controller.editExercises(workout, command, payload);
      }
    } catch (error) {
      if (mounted && stillHere()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is WorkoutValidation
                  ? error.message
                  : 'The workout edit could not be saved.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => editingExercises = false);
    }
  }

  Widget exerciseSection(
    Json workout,
    Json exercise,
    int index, {
    required bool editable,
  }) {
    final sets = (exercise['sets'] as List).cast<Json>();
    final pending = sets.where((s) => s['observation'] == null).toList();
    final skipped = exercise['skipped'] == true;
    final canUndo = ref.watch(supersetEditingProvider);
    final exerciseCount = (workout['exercises'] as List).length;
    final historical = workout['status'] != 'active';
    return Padding(
      key: ValueKey('exercise-${exercise['session_exercise_id']}'),
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              exercise['name'] as String,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          Text(exerciseConvention(exercise)),
          if (skipped) const Text('Remaining sets skipped'),
          if (editable)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: PopupMenuButton<String>(
                enabled: !editingExercises && !finishing,
                tooltip: 'Edit ${exercise['name']}, exercise ${index + 1}',
                onSelected: (action) => editExercise(
                  workout,
                  action,
                  exercise: exercise,
                  index: index,
                ),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'add_set',
                    enabled: !skipped && sets.length < 100,
                    child: const Text('Add set'),
                  ),
                  PopupMenuItem(
                    value: 'earlier',
                    enabled: index > 0,
                    child: const Text('Move earlier'),
                  ),
                  PopupMenuItem(
                    value: 'later',
                    enabled: index + 1 < exerciseCount,
                    child: const Text('Move later'),
                  ),
                  PopupMenuItem(
                    value: 'skip',
                    enabled: !skipped && pending.isNotEmpty,
                    child: const Text('Skip exercise'),
                  ),
                  PopupMenuItem(
                    value: 'substitute',
                    enabled: !skipped && exerciseCount < 50,
                    child: const Text('Substitute exercise'),
                  ),
                ],
              ),
            ),
          if (workout['status'] == 'active' && !skipped)
            PreviousPerformance(
              exercise: exercise,
              sessionId: widget.sessionId,
              onOpenWorkout: (id) => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => WorkoutScreen(sessionId: id)),
              ),
            ),
          const SizedBox(height: 16),
          for (final (index, item) in sets.indexed)
            ListTile(
              key: ValueKey('set-${item['set_id']}'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(switch (item['observation']?['execution_status']) {
                'completed' => Icons.check_circle_outline,
                'partial' => Icons.timelapse,
                'failed' => Icons.cancel_outlined,
                'skipped' => Icons.skip_next_outlined,
                _ => Icons.radio_button_unchecked,
              }),
              title: Text(
                'Set ${index + 1} · ${item['set_class']} · ${item['set_purpose']}',
              ),
              subtitle: Text(
                historical ? historicalSetSummary(item) : setSummary(item),
              ),
              trailing: item['observation'] == null
                  ? null
                  : Semantics(
                      label: exercise['name'] as String,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (canUndo)
                            IconButton(
                              tooltip: 'Undo recorded set ${index + 1}',
                              onPressed: () => confirmUndoSet(exercise, item),
                              icon: const Icon(Icons.undo),
                            ),
                          IconButton(
                            tooltip: 'Correct set ${index + 1}',
                            onPressed: () => openSet(exercise, item),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                        ],
                      ),
                    ),
            ),
          if (workout['status'] == 'active' &&
              !skipped &&
              pending.isNotEmpty) ...[
            const SizedBox(height: 16),
            if (workoutSupersets(workout).any(
              (group) => (group['exercise_ids'] as List).contains(
                exercise['session_exercise_id'],
              ),
            ))
              OutlinedButton(
                onPressed: finishing || editingExercises
                    ? null
                    : () => openSet(exercise, pending.first, correction: false),
                child: const Text('Log next set'),
              )
            else
              SetEditor(
                key: ValueKey(pending.first['set_id']),
                enabled: !finishing && !editingExercises,
                sessionId: widget.sessionId,
                exercise: exercise,
                item: pending.first,
                onSaved: () => unawaited(restoreTimer()),
              ),
          ],
        ],
      ),
    );
  }

  bool erasing = false;

  Future<void> confirmWorkoutErasure(Json workout) async {
    final repository = ref.read(repositoryProvider);
    final coordinator = ref.read(syncCoordinatorProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permanently delete workout?'),
        content: const Text(
          'Sets, drafts and private notes for this workout will be erased. '
          'Synced workouts need a connection and are removed from other devices when they sync.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !mounted ||
        erasing ||
        !identical(ref.read(repositoryProvider), repository)) {
      return;
    }
    setState(() => erasing = true);
    try {
      await eraseReviewedWorkout(repository, coordinator, workout);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      await ref.read(workoutsProvider.notifier).refresh();
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Workout deleted.')));
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(privacyFailure(error))));
      }
    } finally {
      if (mounted) setState(() => erasing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workoutsProvider);
    final repository = ref.watch(repositoryProvider);
    ref.listen(workoutsProvider, (_, next) {
      if (next.hasValue) unawaited(restoreTimer());
    });
    return state.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Workout')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: const Text('Workout')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Workout could not be loaded.'),
              OutlinedButton(
                onPressed: () => ref.invalidate(workoutsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (items) {
        final matches = items.where(
          (w) => w['aggregate_id'] == widget.sessionId,
        );
        if (matches.isEmpty) {
          return const Scaffold(
            body: Center(child: Text('Workout unavailable.')),
          );
        }
        final workout = matches.single;
        final exercises = (workout['exercises'] as List).cast<Json>();
        final structural = ref.watch(structuralWorkoutEditingProvider);
        final editable =
            structural &&
            workout['status'] == 'active' &&
            workout['conflict'] != true;
        final timer = timerDisplay;
        final restRevision = timer?.revision;
        final canChangeRest =
            restRevision != null && !changingTimer && !finishing;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Workout'),
            actions: [
              if (showcaseBuild && workout['status'] != 'active')
                IconButton(
                  tooltip: 'Permanently delete workout',
                  onPressed: erasing
                      ? null
                      : () => confirmWorkoutErasure(workout),
                  icon: const Icon(Icons.delete_outline),
                ),
              if (workout['status'] == 'active')
                PopupMenuButton<String>(
                  tooltip: 'Workout options',
                  enabled: !editingExercises && !finishing && !erasing,
                  onSelected: (choice) => switch (choice) {
                    'discard' => editExercise(workout, 'discard'),
                    'erase' => confirmWorkoutErasure(workout),
                    _ => finish(abandon: true),
                  },
                  itemBuilder: (_) => [
                    if (editable && exercises.isEmpty)
                      const PopupMenuItem(
                        value: 'discard',
                        child: Text('Discard unsynced workout'),
                      ),
                    const PopupMenuItem(
                      value: 'abandon',
                      child: Text('Abandon workout'),
                    ),
                    if (showcaseBuild)
                      const PopupMenuItem(
                        value: 'erase',
                        child: Text('Permanently delete workout'),
                      ),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (erasing) const LinearProgressIndicator(),
                Text(
                  workout['name'] as String,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text('${workout['status']} · ${workoutDate(workout)}'),
                Text('Workout timezone: ${workout['timezone']}'),
                Text(recordedCounts(workout)),
                Text(
                  workout['conflict'] == true
                      ? 'Saved on this device · sync needs review'
                      : ref.watch(syncStatusProvider).value?.label ??
                            'Saved on this device',
                ),
                if (workout['conflict'] == true)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () {
                        if (!identical(
                          ref.read(repositoryProvider),
                          repository,
                        )) {
                          return;
                        }
                        final review = WorkoutConflictReviewScreen(
                          sessionId: widget.sessionId,
                          repository: repository,
                        );
                        Navigator.of(
                          context,
                        ).push<void>(MaterialPageRoute(builder: (_) => review));
                      },
                      child: const Text('Review sync conflict'),
                    ),
                  ),
                WorkoutNoteSection(sessionId: widget.sessionId),
                if (timer != null && workout['status'] == 'active') ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            timer.label,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed:
                                    canChangeRest && timer.remainingSeconds > 0
                                    ? () => adjustTimer(restRevision, -15)
                                    : null,
                                child: const Text(
                                  'Subtract 15s',
                                  semanticsLabel:
                                      'Subtract 15 seconds from rest timer',
                                ),
                              ),
                              TextButton(
                                onPressed: canChangeRest
                                    ? () => adjustTimer(restRevision, 15)
                                    : null,
                                child: const Text(
                                  'Add 15s',
                                  semanticsLabel:
                                      'Add 15 seconds to rest timer',
                                ),
                              ),
                              TextButton(
                                onPressed: canChangeRest
                                    ? () => cancelTimer(restRevision)
                                    : null,
                                child: const Text('Cancel'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (editable) ...[
                  const SizedBox(height: 16),
                  if (exercises.isEmpty) const Text('No exercises yet'),
                  OutlinedButton.icon(
                    onPressed:
                        editingExercises || finishing || exercises.length >= 50
                        ? null
                        : () => editExercise(workout, 'add'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add exercise'),
                  ),
                ],
                if (editable &&
                    ref.watch(supersetEditingProvider) &&
                    exercises.length >= 2)
                  OutlinedButton(
                    onPressed: editingExercises || finishing
                        ? null
                        : () => editSupersets(workout, exercises),
                    child: const Text('Manage supersets'),
                  ),
                for (final (index, group) in workoutSupersets(
                  workout,
                ).indexed) ...[
                  Text(
                    'Superset ${index + 1}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(supersetMembers(group, exercises)),
                  if (workout['status'] == 'active')
                    if (nextSupersetSet(group, exercises) case final next?)
                      OutlinedButton(
                        onPressed: editingExercises || finishing
                            ? null
                            : () => openSet(
                                next.exercise,
                                next.item,
                                correction: false,
                              ),
                        child: Text(
                          'Round ${next.round} · Log ${next.exercise['name']}',
                        ),
                      ),
                ],
                for (final (index, exercise) in exercises.indexed)
                  exerciseSection(workout, exercise, index, editable: editable),
                if (workout['status'] == 'active') ...[
                  const SizedBox(height: 32),
                  OutlinedButton(
                    onPressed:
                        finishing ||
                            editingExercises ||
                            (structural &&
                                !allSets(workout).any(
                                  (set) =>
                                      set['observation'] != null &&
                                      set['observation']['execution_status'] !=
                                          'skipped',
                                ))
                        ? null
                        : finish,
                    child: const Text('Finish workout'),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}

class SetEditor extends ConsumerStatefulWidget {
  final String sessionId;
  final Json exercise;
  final Json item;
  final bool correction;
  final bool enabled;
  final VoidCallback onSaved;
  const SetEditor({
    super.key,
    required this.sessionId,
    required this.exercise,
    required this.item,
    required this.onSaved,
    this.correction = false,
    this.enabled = true,
  });
  @override
  ConsumerState<SetEditor> createState() => _SetEditorState();
}

class _SetEditorState extends ConsumerState<SetEditor>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => !widget.correction;
  final load = TextEditingController();
  final reps = TextEditingController();
  final duration = TextEditingController();
  final distance = TextEditingController();
  String durationUnit = 's';
  String distanceUnit = 'm';
  bool get measured => widget.exercise['measurement_kind'] != null;
  bool get tracksDistance => widget.exercise['measurement_kind'] == 'distance';
  final effort = TextEditingController();
  final reason = TextEditingController();
  final repsFocus = FocusNode(debugLabel: 'Actual reps');
  final effortFocus = FocusNode(debugLabel: 'Actual effort');
  final reasonFocus = FocusNode(debugLabel: 'Correction reason');
  final correctionErrorKey = GlobalKey();
  var scale = 'rir';
  var outcome = 'completed';
  var unit = 'kg';
  var ready = false;
  var saving = false;
  var copying = false;
  Json? restoredCorrection;
  var discardPromptOpen = false;
  Future<void> latestDraftWrite = Future.value();
  var draftFailed = false;
  var retryingDraft = false;
  String? error;
  SetEntryField? errorField;
  String? preferenceNotice;

  @override
  void initState() {
    super.initState();
    unawaited(restore());
  }

  Future<void> restore() async {
    final target = ref.read(repositoryProvider);
    try {
      final actual = widget.item['observation']?['actual'] as Json?;
      final plan = widget.item['planned'] as Json;
      final draft = widget.correction
          ? null
          : await target.draft(widget.item['set_id'] as String);
      String? preferredUnit, preferredScale;
      if (!widget.correction) {
        try {
          final preferences = await target.effectiveEntryPreferences();
          preferredUnit = preferences.unit;
          preferredScale = preferences.effortScale;
        } catch (_) {
          preferenceNotice = 'Entry preferences could not be loaded. Existing set values and defaults are retained; check units before recording.';
        }
      }
      if (!mounted || !identical(ref.read(repositoryProvider), target)) return;
      load.text =
          draft?['load'] as String? ??
          actual?['load']?['value'] as String? ??
          plan['load']?['value'] as String? ??
          '';
      reps.text =
          draft?['reps'] as String? ??
          (actual?['reps'] ?? plan['reps'])?.toString() ??
          '';
      duration.text =
          draft?['duration'] as String? ??
          actual?['duration']?['value'] as String? ??
          '';
      distance.text =
          draft?['distance'] as String? ??
          actual?['distance']?['value'] as String? ??
          '';
      durationUnit =
          draft?['duration_unit'] as String? ??
          actual?['duration']?['unit'] as String? ??
          plan['duration']?['unit'] as String? ??
          's';
      distanceUnit =
          draft?['distance_unit'] as String? ??
          actual?['distance']?['unit'] as String? ??
          plan['distance']?['unit'] as String? ??
          'm';
      effort.text =
          draft?['effort'] as String? ??
          actual?['effort']?['value'] as String? ??
          '';
      scale =
          draft?['effort_scale'] as String? ??
          actual?['effort']?['scale'] as String? ??
          (draft == null ? preferredScale : null) ??
          'rir';
      unit =
          draft?['unit'] as String? ??
          actual?['load']?['unit'] as String? ??
          plan['load']?['unit'] as String? ??
          (draft == null ? preferredUnit : null) ??
          'kg';
      outcome =
          draft?['execution_status'] as String? ??
          widget.item['observation']?['execution_status'] as String? ??
          'completed';
      if (widget.correction) restoredCorrection = entry();
      setState(() => ready = true);
    } catch (_) {
      if (mounted && identical(ref.read(repositoryProvider), target)) {
        setState(() => error = 'Draft could not be restored.');
      }
    }
  }

  void retryDraftRestore() {
    if (!mounted || ready || error == null) return;
    setState(() => error = null);
    unawaited(restore());
  }

  Json entry() => {
    'load': load.text,
    if (measured) ...{
      'duration': duration.text,
      'duration_unit': durationUnit,
      if (tracksDistance) ...{
        'distance': distance.text,
        'distance_unit': distanceUnit,
      },
    } else
      'reps': reps.text,
    'effort': effort.text,
    'effort_scale': scale,
    'execution_status': outcome,
    'unit': unit,
  };

  bool get canStepEntry =>
      ready && !saving && !copying && widget.enabled && outcome != 'skipped';

  void stepReps(int direction) => stepEntry(
    reps,
    SetEntryField.reps,
    (text) => steppedReps(text, direction)?.toString(),
  );

  void stepLoad(String expectedUnit, int direction) {
    if (unit != expectedUnit) return;
    stepEntry(
      load,
      SetEntryField.load,
      (text) => steppedLoad(text, expectedUnit, direction),
    );
  }

  void stepEntry(
    TextEditingController controller,
    SetEntryField field,
    String? Function(String) change,
  ) {
    if (!mounted ||
        !canStepEntry ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final text = change(controller.text);
    if (text == null) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    entryEdited(field);
  }

  void entryEdited(SetEntryField field) {
    if (!widget.correction) {
      unawaited(preserve());
    } else if (errorField != null &&
        (errorField == field ||
            outcome == 'skipped' && errorField != SetEntryField.reason)) {
      setState(() {
        error = null;
        errorField = null;
      });
    }
  }

  void advanceField(TextEditingController field, FocusNode next) {
    if (!mounted ||
        !ready ||
        saving ||
        copying ||
        !widget.enabled ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    field.clearComposing();
    next.requestFocus();
  }

  bool get hasCorrectionEdits =>
      restoredCorrection != null &&
      (!mapEquals(restoredCorrection, entry()) || reason.text.isNotEmpty);

  Future<void> closeCorrection() async {
    if (!mounted || saving || discardPromptOpen) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    if (!hasCorrectionEdits) {
      route.navigator!.pop();
      return;
    }

    discardPromptOpen = true;
    try {
      var decided = false;
      void decide(BuildContext dialogContext, bool discard) {
        if (decided ||
            !dialogContext.mounted ||
            ModalRoute.of(dialogContext)?.isCurrent != true) {
          return;
        }
        decided = true;
        Navigator.of(dialogContext).pop(discard);
      }

      final discard = await showDialog<bool>(
        context: context,
        animationStyle: _workoutModalAnimationStyle(context),
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Discard correction edits?'),
          content: const Text('Your recorded set will stay as it is.'),
          actions: [
            TextButton(
              onPressed: () => decide(context, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => decide(context, true),
              child: const Text('Discard edits'),
            ),
          ],
        ),
      );
      if (discard == true && mounted && route.isCurrent && !saving) {
        route.navigator!.pop();
      }
    } finally {
      discardPromptOpen = false;
    }
  }

  Future<void> preserve() {
    if (widget.correction) return Future.value();
    final repository = ref.read(repositoryProvider);
    final setId = widget.item['set_id'] as String;
    late final Future<void> write;
    void report(bool failed) {
      if (mounted &&
          identical(repository, ref.read(repositoryProvider)) &&
          identical(write, latestDraftWrite) &&
          draftFailed != failed) {
        setState(() => draftFailed = failed);
      }
    }

    write = repository
        .saveDraft(setId, entry())
        .then<void>(
          (_) => report(false),
          onError: (Object _, StackTrace _) => report(true),
        );
    return latestDraftWrite = write;
  }

  Future<void> retryDraftSave() async {
    if (!mounted ||
        !draftFailed ||
        retryingDraft ||
        copying ||
        saving ||
        !widget.enabled) {
      return;
    }
    setState(() => retryingDraft = true);
    try {
      await preserve();
    } finally {
      if (mounted) setState(() => retryingDraft = false);
    }
  }

  Future<void> copyPrevious() async {
    if (copying || saving || !ready || draftFailed || !widget.enabled) return;
    final editorRoute = ModalRoute.of(context);
    if (editorRoute == null || !editorRoute.isCurrent) return;
    final repository = ref.read(repositoryProvider);
    bool editorIsCurrent() =>
        editorRoute.isCurrent &&
        identical(repository, ref.read(repositoryProvider));

    setState(() {
      copying = true;
      error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      Future<void> pending;
      do {
        pending = latestDraftWrite;
        await pending;
      } while (pending != latestDraftWrite);
      if (!mounted || !editorIsCurrent() || draftFailed) return;
      final preview = await repository.previewSetDraftCopy(
        widget.sessionId,
        widget.item['set_id'] as String,
        entry(),
      );
      if (!mounted || !editorIsCurrent()) return;
      final values = preview.values;
      var decisionMade = false;
      void decide(BuildContext dialogContext, bool copy) {
        if (decisionMade ||
            !dialogContext.mounted ||
            ModalRoute.of(dialogContext)?.isCurrent != true) {
          return;
        }
        decisionMade = true;
        Navigator.of(dialogContext).pop(copy);
      }

      final confirmed = await showDialog<bool>(
        context: context,
        animationStyle: _workoutModalAnimationStyle(context),
        builder: (context) => AlertDialog(
          title: const Text('Copy values into this draft?'),
          content: SingleChildScrollView(
            child: Text(
              'Working set ${preview.sourceOrdinal} → set ${preview.targetOrdinal}\n'
              '${values['load']} ${values['unit']} · ${values['reps']} reps\n\n'
              'Replaces this draft’s load and reps. Effort will be blank. '
              'No additional set is created. Record the set only after performing it.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => decide(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => decide(context, true),
              child: const Text('Copy to draft'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted || !editorIsCurrent()) return;
      if (!preview.matchesEntry(entry())) {
        throw WorkoutValidation('Your entry changed. Review a fresh preview.');
      }
      final copied = await repository.applySetDraftCopy(preview);
      if (!mounted || !identical(repository, ref.read(repositoryProvider))) {
        return;
      }
      if (!preview.matchesEntry(entry())) {
        await preserve();
        throw WorkoutValidation(
          'Your newer entry was retained. Review it before recording.',
        );
      }
      setState(() {
        load.text = copied['load'] as String;
        reps.text = copied['reps'] as String;
        effort.clear();
        unit = copied['unit'] as String;
        error = 'Copied to an editable draft. The set has not been recorded.';
      });
    } catch (exception) {
      if (mounted && identical(repository, ref.read(repositoryProvider))) {
        setState(
          () => error = exception is WorkoutValidation
              ? exception.message
              : 'Copy failed. Your entry is retained; retry.',
        );
      }
    } finally {
      if (mounted) setState(() => copying = false);
    }
  }

  Future<void> save() async {
    if (saving || copying || !ready || !widget.enabled) return;
    final route = widget.correction ? ModalRoute.of(context) : null;
    if (widget.correction && route?.isCurrent != true) return;
    setState(() {
      saving = true;
      error = null;
      errorField = null;
    });
    try {
      final saved = await ref
          .read(workoutsProvider.notifier)
          .record(
            widget.sessionId,
            widget.exercise,
            widget.item,
            entry(),
            reason: widget.correction ? reason.text : null,
          );
      if (mounted && saved) widget.onSaved();
    } catch (exception) {
      if (mounted) {
        setState(() {
          error = exception is WorkoutValidation
              ? exception.message
              : 'Local save failed. Your entry is still here; retry.';
          if (widget.correction && exception is WorkoutValidation) {
            errorField = exception.field;
          }
        });
        if (route != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final target = correctionErrorKey.currentContext;
            if (mounted && route.isCurrent && error != null && target != null) {
              unawaited(Scrollable.ensureVisible(target));
            }
          });
        }
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget measurementField(
    SetEntryField field,
    TextEditingController controller,
    String selectedUnit,
    Map<String, String> units,
    String label,
    ValueChanged<String> select, {
    FocusNode? focus,
  }) {
    final enabled = !saving && !copying && widget.enabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          focusNode: focus,
          enabled: enabled,
          decoration: InputDecoration(labelText: '$label ($selectedUnit)'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => entryEdited(field),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey((field, selectedUnit)),
          initialValue: selectedUnit,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: field == SetEntryField.duration
                ? 'Duration unit'
                : 'Distance unit',
          ),
          items: [
            for (final unit in units.entries)
              DropdownMenuItem(value: unit.key, child: Text(unit.value)),
          ],
          onChanged: enabled
              ? (choice) {
                  setState(() => select(choice!));
                  entryEdited(field);
                }
              : null,
        ),
      ],
    );
  }

  @override
  void dispose() {
    repsFocus.dispose();
    effortFocus.dispose();
    reasonFocus.dispose();
    load.dispose();
    reps.dispose();
    duration.dispose();
    distance.dispose();
    effort.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final title = Text(
      widget.correction ? 'Correct recorded set' : 'Record next set',
      style: Theme.of(context).textTheme.titleLarge,
    );
    final loadUnit = unit;
    final loadStep = loadStepByUnit[loadUnit];
    final plannedMeasurement =
        widget.item['planned'][tracksDistance ? 'distance' : 'duration']
            as Json?;
    final feedback = error == null
        ? null
        : Semantics(
            key: widget.correction && ready ? correctionErrorKey : null,
            liveRegion: true,
            child: Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          );
    List<Widget> fieldFeedback(SetEntryField field) => [
      if (feedback != null && errorField == field) ...[
        const SizedBox(height: 8),
        feedback,
      ],
    ];
    final saveAction = FilledButton.icon(
      onPressed: saving || copying || !widget.enabled ? null : save,
      icon: const Icon(Icons.check),
      label: Text(
        saving
            ? 'Saving on device…'
            : widget.correction
            ? 'Save correction'
            : 'Record set',
      ),
    );
    Widget editor({required bool inlineSave}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.correction)
          Row(
            children: [
              Expanded(child: title),
              IconButton(
                onPressed: saving ? null : closeCorrection,
                tooltip: 'Close correction',
                icon: const Icon(Icons.close),
              ),
            ],
          )
        else
          title,
        const SizedBox(height: 8),
        if (!widget.correction)
          const Text('Template suggestion · edit to match your actual work'),
        const SizedBox(height: 16),
        if (preferenceNotice != null) Text(preferenceNotice!),
        if (feedback != null && (!widget.correction || !ready)) ...[
          feedback,
          const SizedBox(height: 12),
        ],
        if (!ready) ...[
          if (error == null)
            const LinearProgressIndicator()
          else
            TextButton(
              onPressed: retryDraftRestore,
              child: const Text('Retry draft restore'),
            ),
        ] else ...[
          if (draftFailed) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                'Draft could not be saved. Your entry is still here.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            TextButton(
              onPressed: retryingDraft || saving || copying || !widget.enabled
                  ? null
                  : retryDraftSave,
              child: const Text('Retry draft save'),
            ),
          ],
          if (!widget.correction && !measured) ...[
            OutlinedButton.icon(
              onPressed: saving || copying || draftFailed || !widget.enabled
                  ? null
                  : copyPrevious,
              icon: const Icon(Icons.copy),
              label: Text(
                copying ? 'Preparing draft…' : 'Use previous working set',
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (widget.exercise['loading_basis'] != 'bodyweight_only') ...[
            TextField(
              controller: load,
              enabled: !saving && !copying && widget.enabled,
              decoration: InputDecoration(
                labelText: 'Load ($unit, ${loadConvention(widget.exercise)})',
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              onEditingComplete: () => advanceField(load, repsFocus),
              onChanged: (_) => entryEdited(SetEntryField.load),
            ),
            ...fieldFeedback(SetEntryField.load),
            if (loadStep != null)
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: load,
                builder: (context, value, _) => Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                      onPressed:
                          canStepEntry &&
                              steppedLoad(value.text, loadUnit, -1) != null
                          ? () => stepLoad(loadUnit, -1)
                          : null,
                      child: Text(
                        '−$loadStep $loadUnit',
                        semanticsLabel: 'Decrease load by $loadStep $loadUnit',
                      ),
                    ),
                    TextButton(
                      onPressed:
                          canStepEntry &&
                              steppedLoad(value.text, loadUnit, 1) != null
                          ? () => stepLoad(loadUnit, 1)
                          : null,
                      child: Text(
                        '+$loadStep $loadUnit',
                        semanticsLabel: 'Increase load by $loadStep $loadUnit',
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
          ],
          if (measured) ...[
            if (plannedMeasurement != null)
              Text(
                'Planned ${plannedMeasurement['value']} ${plannedMeasurement['unit']}',
              ),
            if (tracksDistance) ...[
              measurementField(
                SetEntryField.distance,
                distance,
                distanceUnit,
                {'m': 'Metres (m)', 'km': 'Kilometres (km)'},
                'Actual distance',
                (value) => distanceUnit = value,
                focus: repsFocus,
              ),
              ...fieldFeedback(SetEntryField.distance),
              const SizedBox(height: 12),
            ],
            measurementField(
              SetEntryField.duration,
              duration,
              durationUnit,
              {'s': 'Seconds (s)', 'min': 'Minutes (min)'},
              tracksDistance ? 'Duration (optional)' : 'Actual duration',
              (value) => durationUnit = value,
              focus: tracksDistance ? null : repsFocus,
            ),
            ...fieldFeedback(SetEntryField.duration),
          ] else ...[
            TextField(
              controller: reps,
              focusNode: repsFocus,
              enabled: !saving && !copying && widget.enabled,
              decoration: const InputDecoration(labelText: 'Actual reps'),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              onEditingComplete: () => advanceField(reps, effortFocus),
              onChanged: (_) => entryEdited(SetEntryField.reps),
            ),
            ...fieldFeedback(SetEntryField.reps),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: reps,
              builder: (context, value, _) => Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Decrease reps by one',
                    icon: const Icon(Icons.remove),
                    onPressed:
                        canStepEntry && steppedReps(value.text, -1) != null
                        ? () => stepReps(-1)
                        : null,
                  ),
                  IconButton(
                    tooltip: 'Increase reps by one',
                    icon: const Icon(Icons.add),
                    onPressed:
                        canStepEntry && steppedReps(value.text, 1) != null
                        ? () => stepReps(1)
                        : null,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: outcome,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Outcome'),
            items: const [
              DropdownMenuItem(value: 'completed', child: Text('Completed')),
              DropdownMenuItem(value: 'partial', child: Text('Partial')),
              DropdownMenuItem(value: 'failed', child: Text('Failed attempt')),
              DropdownMenuItem(value: 'skipped', child: Text('Skipped')),
            ],
            onChanged: saving || copying || !widget.enabled
                ? null
                : (value) {
                    setState(() => outcome = value!);
                    entryEdited(
                      measured
                          ? tracksDistance
                                ? SetEntryField.distance
                                : SetEntryField.duration
                          : SetEntryField.reps,
                    );
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: scale,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Effort scale'),
            items: const [
              DropdownMenuItem(
                value: 'rir',
                child: Text('RIR · whole values 0–10'),
              ),
              DropdownMenuItem(
                value: 'rpe',
                child: Text('RPE · half steps 1–10'),
              ),
            ],
            onChanged: saving || copying || !widget.enabled
                ? null
                : (value) {
                    setState(() => scale = value!);
                    entryEdited(SetEntryField.effort);
                  },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: effort,
            focusNode: effortFocus,
            enabled: !saving && !copying && widget.enabled,
            decoration: const InputDecoration(
              labelText: 'Actual effort (optional)',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: widget.correction
                ? TextInputAction.next
                : TextInputAction.done,
            onEditingComplete: widget.correction
                ? () => advanceField(effort, reasonFocus)
                : null,
            onChanged: (_) => entryEdited(SetEntryField.effort),
            onSubmitted: widget.correction ? null : (_) => save(),
          ),
          ...fieldFeedback(SetEntryField.effort),
          if (widget.correction) ...[
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              focusNode: reasonFocus,
              enabled: !saving && !copying && widget.enabled,
              maxLength: correctionReasonLimit,
              decoration: const InputDecoration(labelText: 'Correction reason'),
              textInputAction: TextInputAction.done,
              onChanged: (_) => entryEdited(SetEntryField.reason),
              onSubmitted: (_) => save(),
            ),
            ...fieldFeedback(SetEntryField.reason),
            if (feedback != null && errorField == null) ...[
              const SizedBox(height: 12),
              feedback,
            ],
          ],
          if (inlineSave) ...[const SizedBox(height: 20), saveAction],
        ],
      ],
    );
    if (!widget.correction) return editor(inlineSave: true);
    return PopScope<void>(
      // Check the live form when dismissal arrives, even before a rebuild.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(closeCorrection());
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Give fields and a wrapping action room when the keyboard is open.
          final minimumHeight =
              120 + MediaQuery.textScalerOf(context).scale(56);
          final pinSave = ready && constraints.maxHeight >= minimumHeight;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: editor(inlineSave: !pinSave),
                ),
              ),
              if (pinSave)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: saveAction,
                ),
            ],
          );
        },
      ),
    );
  }
}
