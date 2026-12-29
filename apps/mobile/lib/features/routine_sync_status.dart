import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workout_repository.dart';
import '../domain/routine.dart';
import '../domain/workout.dart';
import '../sync/coordinator.dart';
import 'superset_editor.dart';
import 'sync_provider.dart';
import 'workout_controller.dart';

/// UI invalidation only. Scheduling and delivery remain in SyncCoordinator.
final routineChangesProvider = StreamProvider.autoDispose<int>((ref) {
  final repository = ref.watch(repositoryProvider);
  final coordinator = ref.watch(syncCoordinatorProvider);
  final changes = StreamController<int>();
  var revision = 0;
  changes.add(revision);
  void changed(void _) {
    if (!changes.isClosed) changes.add(++revision);
  }

  final local = repository.commits.listen(changed);
  final remote = coordinator?.installations.listen(changed);
  ref.onDispose(() {
    unawaited(local.cancel());
    unawaited(remote?.cancel());
    unawaited(changes.close());
  });
  return changes.stream;
});

final routineDeliveryProvider = FutureProvider.autoDispose
    .family<Json?, String>((ref, id) {
      ref.watch(routineChangesProvider);
      return ref.watch(repositoryProvider).routineSyncDetails(id);
    });

class RoutineSyncStatus extends ConsumerStatefulWidget {
  final SavedRoutine routine;
  const RoutineSyncStatus({super.key, required this.routine});
  @override
  ConsumerState<RoutineSyncStatus> createState() => _RoutineSyncStatusState();
}

class _RoutineSyncStatusState extends ConsumerState<RoutineSyncStatus> {
  final retryFocus = FocusNode();
  bool retrying = false;
  @override
  void dispose() {
    retryFocus.dispose();
    super.dispose();
  }

  Future<void> retry(
    SyncCoordinator coordinator,
    WorkoutRepository repository,
  ) async {
    if (retrying ||
        !identical(ref.read(repositoryProvider), repository) ||
        !identical(ref.read(syncCoordinatorProvider), coordinator)) {
      return;
    }
    final restoreFocus = retryFocus.hasFocus;
    setState(() => retrying = true);
    try {
      await coordinator.synchronize(force: true);
    } finally {
      if (mounted && identical(ref.read(repositoryProvider), repository)) {
        setState(() => retrying = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && restoreFocus && retryFocus.canRequestFocus) {
            retryFocus.requestFocus();
          }
        });
      }
    }
  }

  Future<void> review(WorkoutRepository repository) async {
    try {
      final conflict = await repository.routineConflictReview(
        widget.routine.id,
      );
      if (!mounted ||
          !identical(ref.read(repositoryProvider), repository) ||
          conflict == null ||
          ref.read(syncCoordinatorProvider)?.status.phase ==
              SyncPhase.accountDisabled) {
        return;
      }
      final cloudPlan = conflict.cloudPlan;
      final choice = await showDialog<RoutineResolutionChoice>(
        context: context,
        builder: (context) => Consumer(
          builder: (context, ref, _) {
            final available =
                identical(ref.watch(repositoryProvider), repository) &&
                ref.watch(syncStatusProvider).value?.phase !=
                    SyncPhase.accountDisabled;
            return AlertDialog(
              title: const Text('Routine conflict'),
              content: SingleChildScrollView(
                child: available
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ..._planPreview(
                            'Your saved plan',
                            conflict.local.plan,
                          ),
                          const SizedBox(height: 16),
                          if (cloudPlan != null)
                            ..._planPreview('Cloud plan', cloudPlan)
                          else
                            const Text(
                              'The cloud plan is unavailable. Your saved plan is retained.',
                            ),
                        ],
                      )
                    : const Text(
                        'This account is unavailable. Return to sign in.',
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(available ? 'Resolve later' : 'Close'),
                ),
                if (available && cloudPlan != null)
                  for (final choice in RoutineResolutionChoice.values)
                    TextButton(
                      onPressed: () => Navigator.pop(context, choice),
                      child: Text(_choiceLabel(choice)),
                    ),
              ],
            );
          },
        ),
      );
      if (choice == null ||
          !mounted ||
          !identical(ref.read(repositoryProvider), repository)) {
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(_choiceLabel(choice)),
          content: Text(switch (choice) {
            RoutineResolutionChoice.keepLocal =>
              'Your saved plan will sync as a new version of this routine.',
            RoutineResolutionChoice.keepRemote => 'The downloaded cloud plan will be used for future workouts on this device.',
            RoutineResolutionChoice.saveBoth => 'The cloud plan stays on this routine. Your saved plan becomes a separate routine and syncs when connected.',
          }),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
      if (confirmed == true &&
          mounted &&
          identical(ref.read(repositoryProvider), repository)) {
        await repository.resolveRoutineConflict(conflict, choice);
      }
    } catch (error) {
      if (mounted && identical(ref.read(repositoryProvider), repository)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is WorkoutValidation ? error.toString() : 'The routine conflict could not be updated. Your saved work is retained.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(repositoryProvider);
    final coordinator = ref.watch(syncCoordinatorProvider);
    final status = ref.watch(syncStatusProvider).value ?? coordinator?.status;
    final read = ref.watch(routineDeliveryProvider(widget.routine.id));
    final details = read.hasValue && !read.isLoading && !read.hasError
        ? read.value
        : null;
    final capable =
        coordinator?.routineConnection != null ||
        coordinator?.supersetConnection != null;
    if (widget.routine.ownerId != repository.ownerId ||
        status?.phase == SyncPhase.accountDisabled) {
      return const SizedBox.shrink();
    }
    final conflict = details?['has_conflict'] == 1;
    final rejected = details?['mutation_state'] == 'rejected';
    final pending = (details?['pending_count'] as int? ?? 0) > 0;
    final accepted =
        details != null &&
        details['server_revision'] > 0 &&
        !pending &&
        !conflict &&
        details['working_template_id'] == widget.routine.templateId &&
        details['accepted_template_id'] == widget.routine.templateId;
    final interruption = status?.cloudInterruptionLabel;
    final deliveryLabel =
        status?.phase == SyncPhase.attention &&
            (pending || status?.code != null)
        ? 'Sync needs attention'
        : accepted
        ? 'Synchronized'
        : status?.phase == SyncPhase.syncing && pending
        ? 'Synchronizing routine'
        : pending
        ? 'Pending routine sync'
        : 'Saved on this device';
    final label = conflict && !rejected
        ? 'Routine conflict'
        : !capable
        ? 'Saved on this device'
        : rejected || read.hasError
        ? 'Sync needs attention'
        : status?.phase == SyncPhase.authenticationRequired
        ? 'Cloud sign-in required'
        : interruption ?? deliveryLabel;
    final busy = retrying || status?.phase == SyncPhase.syncing;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            label:
                'Routine synchronization: $label. ${widget.routine.plan.name}',
            child: ExcludeSemantics(child: Text(label)),
          ),
          if (conflict)
            const Text(
              'Your saved work is retained. Other workouts can still synchronize.',
            ),
          if (capable && status?.cloudInterruptionExplanation != null)
            Text(status!.cloudInterruptionExplanation!),
          if (capable || conflict)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (capable && coordinator != null)
                  OutlinedButton.icon(
                    key: ValueKey('routine-sync-retry-${widget.routine.id}'),
                    focusNode: retryFocus,
                    onPressed:
                        busy ||
                            status?.phase == SyncPhase.authenticationRequired
                        ? null
                        : () => retry(coordinator, repository),
                    icon: const Icon(Icons.sync),
                    label: Text(
                      conflict
                          ? 'Refresh cloud status'
                          : accepted
                          ? 'Sync routine'
                          : 'Retry routine sync',
                    ),
                  ),
                if (conflict)
                  TextButton(
                    key: ValueKey('routine-sync-review-${widget.routine.id}'),
                    onPressed: () => review(repository),
                    child: const Text('Review conflict'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

String _choiceLabel(RoutineResolutionChoice choice) => switch (choice) {
  RoutineResolutionChoice.keepLocal => 'Keep local',
  RoutineResolutionChoice.keepRemote => 'Keep remote',
  RoutineResolutionChoice.saveBoth => 'Save both',
};

List<Widget> _planPreview(String label, RoutinePlan plan) => [
  Semantics(header: true, child: Text(label)),
  Text(plan.name),
  for (final (index, exercise) in plan.exercises.indexed) ...[
    Text('${index + 1}. ${exercise['name']}'),
    Text(
      (exercise['sets'] as List)
          .map((raw) {
            final set = raw as Json;
            final target = set['planned'] as Json;
            final load = target['load'] as Json?;
            return '${set['set_class'] ?? 'working'} · ${target['reps'] == null ? 'No rep target' : '${target['reps']} reps'}'
                '${load == null ? '' : ' · ${load['value']} ${load['unit']}'} · ${target['rest_seconds'] ?? 120}s rest';
          })
          .join('\n'),
    ),
  ],
  for (final group in plan.supersets)
    Text(
      'Superset: ${supersetMembers(group, plan.exercises)} · ${group['rest_seconds']}s group rest',
    ),
];
