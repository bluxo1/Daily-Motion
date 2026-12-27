import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workout_repository.dart';
import '../domain/workout.dart';
import '../sync/coordinator.dart';
import 'sync_provider.dart';
import 'workout_controller.dart';
import 'workout_presentation.dart';

final _reviewProvider = FutureProvider.autoDispose
    .family<WorkoutConflictReview?, String>((ref, sessionId) {
      ref.watch(workoutsProvider);
      return ref.watch(repositoryProvider).workoutConflictReview(sessionId);
    });

class WorkoutConflictReviewScreen extends ConsumerWidget {
  final String sessionId;
  final WorkoutRepository repository;

  const WorkoutConflictReviewScreen({
    super.key,
    required this.sessionId,
    required this.repository,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status =
        ref.watch(syncStatusProvider).value ??
        ref.watch(syncCoordinatorProvider)?.status;
    final available =
        identical(ref.watch(repositoryProvider), repository) &&
        status?.phase != SyncPhase.accountDisabled;
    final body = available
        ? ref
              .watch(_reviewProvider(sessionId))
              .when(
                skipLoadingOnRefresh: false,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => _message(
                  'The conflict could not be loaded.',
                  action: TextButton(
                    onPressed: () => ref.invalidate(_reviewProvider(sessionId)),
                    child: const Text('Retry'),
                  ),
                ),
                data: (review) => review == null
                    ? _message('This workout conflict is no longer available.')
                    : _comparison(context, ref, review),
              )
        : _message('This account is unavailable.');
    return Scaffold(
      appBar: AppBar(title: const Text('Workout sync conflict')),
      body: SafeArea(child: body),
    );
  }

  Widget _message(String text, {Widget? action}) => ListView(
    padding: const EdgeInsets.all(16),
    children: [Text(text), ?action],
  );

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    WorkoutConflictReview review, {
    required WorkoutResolutionChoice choice,
  }) async {
    if (!identical(ref.read(repositoryProvider), repository) ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    try {
      if (choice != WorkoutResolutionChoice.keepLocal) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            title: Text(switch (choice) {
              WorkoutResolutionChoice.keepLocalWithBackup =>
                'Replace the cloud workout?',
              WorkoutResolutionChoice.saveBoth => 'Save both versions?',
              _ => 'Keep remote version?',
            }),
            content: Text(switch (choice) {
              WorkoutResolutionChoice.keepLocalWithBackup =>
                'Your workout will replace the cloud workout after the server confirms. '
                    'The current cloud workout will be saved as a separate copy.',
              WorkoutResolutionChoice.saveBoth =>
                'The cloud workout will stay in place. The server will save '
                    'your recorded workout as a separate workout. Set drafts '
                    'will be kept in the local resolution archive.',
              _ =>
                'After the server confirms, the downloaded version will replace '
                    'this workout on this device. Pending changes and set drafts '
                    'will be kept in the local resolution archive.',
            }),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialog).pop(true),
                child: Text(switch (choice) {
                  WorkoutResolutionChoice.keepLocalWithBackup =>
                    'Keep local and save cloud copy',
                  WorkoutResolutionChoice.saveBoth => 'Save separate workout',
                  _ => 'Replace local changes',
                }),
              ),
            ],
          ),
        );
        if (confirmed != true ||
            !context.mounted ||
            !identical(ref.read(repositoryProvider), repository) ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        switch (choice) {
          case WorkoutResolutionChoice.keepLocalWithBackup:
            await repository.queueConfirmedStructuralKeepLocal(review);
          case WorkoutResolutionChoice.saveBoth:
            await repository.queueConfirmedSaveBoth(
              review,
              contract5: ref.read(structuralWorkoutEditingProvider),
            );
          case WorkoutResolutionChoice.keepRemote:
            await repository.queueConfirmedKeepRemote(review);
          case WorkoutResolutionChoice.keepLocal:
            return;
        }
      } else {
        await repository.queueKeepLocal(
          review,
          contract5: ref.read(structuralWorkoutEditingProvider),
        );
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is WorkoutValidation
                ? error.toString()
                : 'The resolution could not be queued. Try again.',
          ),
        ),
      );
    }
    if (context.mounted) ref.invalidate(_reviewProvider(sessionId));
  }

  Widget _comparison(
    BuildContext context,
    WidgetRef ref,
    WorkoutConflictReview review,
  ) {
    final local = review.local;
    final cloud = review.cloud;
    final structural = review.hasStructuralDifference;
    final canReplaceStructure =
        ref.watch(syncCoordinatorProvider)?.structuralWorkoutConnection != null;
    final localSets = _sets(local);
    final cloudSets = cloud == null ? <String, _SetEntry>{} : _sets(cloud);
    final changedIds = cloud == null
        ? const <String>[]
        : [
            for (final id in {...localSets.keys, ...cloudSets.keys})
              if (_setDetails(localSets[id]) != _setDetails(cloudSets[id])) id,
          ];
    final heading = Theme.of(context).textTheme.titleMedium;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: changedIds.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(local['name'] as String, style: heading),
              Text(workoutDate(local)),
              const SizedBox(height: 16),
              Text('On this device · ${local['status']}'),
              Text(recordedCounts(local)),
              const SizedBox(height: 12),
              if (cloud == null)
                const Text('A cloud version is unavailable on this device.')
              else ...[
                Text('Last downloaded cloud version · ${cloud['status']}'),
                Text(recordedCounts(cloud)),
                const SizedBox(height: 12),
                if (structural) ...[
                  Text('Exercise order on this device', style: heading),
                  Text(_exerciseOrder(local)),
                  Text('Exercise order in the cloud', style: heading),
                  Text(_exerciseOrder(cloud)),
                  const SizedBox(height: 12),
                ],
                if (review.resolutionPending)
                  Text(switch (review.resolutionCommand) {
                    'keep_remote' => 'Keep remote is queued. The local workout will stay in place until the server confirms it.',
                    'keep_local_with_backup' => 'Keep local is queued. The cloud copy will be available after the server confirms.',
                    'save_both' => 'Save both is queued. Your workout will stay in place until the server confirms the copy.',
                    _ => 'Keep local is queued. This workout will stay in conflict until the server confirms it.',
                  })
                else ...[
                  if (review.resolutionError != null)
                    Text(switch (review.resolutionError) {
                      'revision_conflict' ||
                      'generation_conflict' ||
                      'resolution_superseded' => 'The cloud version changed. Review both versions again.',
                      _ => 'The resolution could not be applied. Your workout is still saved on this device.',
                    }),
                  if (review.generation != null)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: structural && !canReplaceStructure
                              ? null
                              : () => _resolve(
                                  context,
                                  ref,
                                  review,
                                  choice: structural
                                      ? WorkoutResolutionChoice
                                            .keepLocalWithBackup
                                      : WorkoutResolutionChoice.keepLocal,
                                ),
                          child: const Text('Keep local version'),
                        ),
                        if (!structural || !canReplaceStructure)
                          OutlinedButton(
                            onPressed: () => _resolve(
                              context,
                              ref,
                              review,
                              choice: WorkoutResolutionChoice.keepRemote,
                            ),
                            child: const Text('Keep remote version'),
                          ),
                        if (!structural || !canReplaceStructure)
                          OutlinedButton(
                            onPressed: () => _resolve(
                              context,
                              ref,
                              review,
                              choice: WorkoutResolutionChoice.saveBoth,
                            ),
                            child: const Text('Save both versions'),
                          ),
                      ],
                    ),
                ],
                const SizedBox(height: 12),
                if (changedIds.isEmpty && !structural)
                  const Text('The displayed set values match.')
                else if (changedIds.isNotEmpty)
                  Text('Set differences', style: heading),
              ],
            ],
          );
        }
        final id = changedIds[index - 1];
        final onDevice = localSets[id];
        final downloaded = cloudSets[id];
        final row = (onDevice ?? downloaded)!;
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  '${row.exercise['name']} · Exercise ${row.exerciseOrdinal} · Set ${row.setOrdinal}',
                  style: heading,
                ),
              ),
              const SizedBox(height: 8),
              const Text('On this device'),
              Text(_setDetails(onDevice)),
              const SizedBox(height: 8),
              const Text('Last downloaded cloud version'),
              Text(_setDetails(downloaded)),
            ],
          ),
        );
      },
    );
  }
}

typedef _SetEntry = ({
  Json exercise,
  Json set,
  int exerciseOrdinal,
  int setOrdinal,
});

Map<String, _SetEntry> _sets(Json workout) => {
  for (final (exerciseIndex, exercise)
      in (workout['exercises'] as List).cast<Json>().indexed)
    for (final (setIndex, set)
        in (exercise['sets'] as List).cast<Json>().indexed)
      set['set_id'] as String: (
        exercise: exercise,
        set: set,
        exerciseOrdinal: exerciseIndex + 1,
        setOrdinal: setIndex + 1,
      ),
};

String _setDetails(_SetEntry? entry) => entry == null
    ? 'Set unavailable in this version.'
    : '${entry.set['set_class']} · ${entry.set['set_purpose']}\n'
          '${exerciseConvention(entry.exercise)}\n${setSummary(entry.set)}';

String _exerciseOrder(Json workout) {
  final exercises = (workout['exercises'] as List).cast<Json>();
  if (exercises.isEmpty) return 'No exercises';
  return [
    for (final exercise in exercises)
      '${exercise['name']}${exercise['skipped'] == true ? ' (remaining sets skipped)' : ''}',
  ].join('\n');
}
