import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workout_repository.dart';
import '../domain/workout.dart';
import 'sync_provider.dart';
import 'workout_controller.dart';

final accountPreferencesProvider = FutureProvider<AccountPreferenceState>((
  ref,
) {
  final repository = ref.watch(repositoryProvider);
  final coordinator = ref.watch(syncCoordinatorProvider);
  final local = repository.commits.listen((_) => ref.invalidateSelf());
  final remote = coordinator?.installations.listen((_) => ref.invalidateSelf());
  ref.onDispose(() {
    unawaited(local.cancel());
    unawaited(remote?.cancel());
  });
  return repository.accountPreferences();
});

class AccountPreferenceGate extends ConsumerWidget {
  final Widget training;
  final Future<void> Function()? signOut;

  const AccountPreferenceGate({
    super.key,
    required this.training,
    this.signOut,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(accountPreferencesProvider).value;
    if (preferences == null ||
        preferences.setupRequired ||
        (preferences.setup == 'optional' && preferences.pending == null)) {
      return AccountPreferencesScreen(onboarding: true, signOut: signOut);
    }
    return training;
  }
}

class AccountPreferencesScreen extends ConsumerStatefulWidget {
  final bool onboarding;
  final Future<void> Function()? signOut;

  const AccountPreferencesScreen({
    super.key,
    this.onboarding = false,
    this.signOut,
  });

  @override
  ConsumerState<AccountPreferencesScreen> createState() =>
      _AccountPreferencesScreenState();
}

class _AccountPreferencesScreenState
    extends ConsumerState<AccountPreferencesScreen> {
  Json? reviewed;
  String? reviewedConflict;
  String? unit, focus, effort, notice;
  bool saving = false;

  void useValues(Json? value) {
    unit = value?['unit'] as String?;
    focus = value?['focus'] as String?;
    effort = value?['effort_scale'] as String?;
  }

  Future<void> run(
    Future<void> Function(WorkoutRepository) action, {
    bool reset = false,
  }) async {
    if (saving) return;
    final repository = ref.read(repositoryProvider);
    setState(() {
      saving = true;
      notice = null;
    });
    try {
      await action(repository);
      if (!mounted) return;
      if (reset) reviewed = null;
      ref.invalidate(accountPreferencesProvider);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => notice = 'The preferences could not be saved. Your choices are still here. Review the account values and try again.',
      );
      ref.invalidate(accountPreferencesProvider);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget choice(
    String label,
    String? value,
    Map<String, String> choices,
    ValueChanged<String?> select,
  ) => DropdownButtonFormField<String>(
    key: ValueKey((label, value)),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in choices.entries)
        DropdownMenuItem(value: item.key, child: Text(item.value)),
    ],
    onChanged: saving ? null : (value) => setState(() => select(value)),
  );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountPreferencesProvider).value;
    final cloud = state?.cloud;
    if (cloud != null &&
        (reviewed == null ||
            state!.conflicted && reviewedConflict != state.pending)) {
      reviewed = cloud;
      reviewedConflict = state!.conflicted ? state.pending : null;
      useValues(
        state.pendingChoices?['action'] == 'save'
            ? state.pendingChoices
            : cloud,
      );
    }
    final needsReview =
        cloud != null &&
        reviewed != null &&
        (cloud['revision'] != reviewed!['revision'] ||
            cloud['generation'] != reviewed!['generation']);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.onboarding ? 'Set up training' : 'Account preferences',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (notice != null)
              Semantics(liveRegion: true, child: Text(notice!)),
            if (cloud == null) ...[
              const Text('Connect to load account training preferences.'),
              TextButton(
                onPressed: () {
                  ref.invalidate(accountPreferencesProvider);
                  unawaited(
                    ref.read(syncCoordinatorProvider)?.synchronize(force: true),
                  );
                },
                child: const Text('Retry'),
              ),
            ] else if (state!.uploadBody != null) ...[
              const Text(
                'Saved on this device. Your account update is waiting to sync.',
              ),
              TextButton(
                onPressed: () => unawaited(
                  ref.read(syncCoordinatorProvider)?.synchronize(force: true),
                ),
                child: const Text('Sync now'),
              ),
            ] else ...[
              if (state.conflicted) ...[
                const Text(
                  'The account preferences changed. Review both sets of choices before saving again.',
                ),
                Text(
                  'Account choices: ${cloud['unit'] ?? 'unset'}, ${cloud['focus'] ?? 'unset'}, ${(cloud['effort_scale'] as String?)?.toUpperCase() ?? 'no effort scale'}',
                ),
                TextButton(
                  onPressed: saving
                      ? null
                      : () => run(
                          (repository) =>
                              repository.useConfirmedAccountPreferences(
                                state.pending!,
                                cloud,
                              ),
                          reset: true,
                        ),
                  child: const Text('Use account values'),
                ),
              ],
              const Text(
                'Account choices apply to new blank entries. Saved workouts and drafts keep their original values.',
              ),
              TextButton(
                onPressed: saving
                    ? null
                    : () => run((repository) async {
                        final device = await repository.entryPreferences();
                        if (!mounted) return;
                        setState(() {
                          unit = device.unit;
                          focus = device.focus;
                          effort = device.effortScale;
                        });
                      }),
                child: const Text('Load choices from this device'),
              ),
              choice('Load unit', unit, {
                'kg': 'Kilograms (kg)',
                'lb': 'Pounds (lb)',
              }, (value) => unit = value),
              const SizedBox(height: 12),
              choice('Training focus', focus, {
                'strength': 'Strength',
                'hypertrophy': 'Hypertrophy',
              }, (value) => focus = value),
              const SizedBox(height: 12),
              choice('Effort scale (optional)', effort ?? '', {
                '': 'No preference',
                'rir': 'RIR',
                'rpe': 'RPE',
              }, (value) => effort = value == '' ? null : value),
              const SizedBox(height: 16),
              FilledButton(
                onPressed:
                    saving || unit == null || focus == null || needsReview
                    ? null
                    : () => run(
                        (repository) => repository.queueAccountPreferences(
                          reviewed: reviewed!,
                          skip: false,
                          unit: unit,
                          focus: focus,
                          effortScale: effort,
                        ),
                        reset: true,
                      ),
                child: Text(
                  state.conflicted
                      ? 'Resubmit my choices'
                      : 'Save account preferences',
                ),
              ),
              if (state.setup == 'optional')
                TextButton(
                  onPressed: saving
                      ? null
                      : () => run(
                          (repository) => repository.queueAccountPreferences(
                            reviewed: cloud,
                            skip: true,
                          ),
                          reset: true,
                        ),
                  child: const Text('Skip setup'),
                ),
              if (needsReview) ...[
                Text(
                  'The account now uses ${cloud['unit'] ?? 'no unit preference'}, '
                  '${cloud['focus'] ?? 'no focus preference'}, '
                  '${(cloud['effort_scale'] as String?)?.toUpperCase() ?? 'no effort scale'}.',
                ),
                TextButton(
                  onPressed: saving
                      ? null
                      : () => setState(() => reviewed = cloud),
                  child: const Text('Review latest values and keep my edits'),
                ),
                TextButton(
                  onPressed: saving
                      ? null
                      : () => setState(() {
                          reviewed = cloud;
                          useValues(cloud);
                        }),
                  child: const Text('Load latest account choices'),
                ),
              ],
            ],
            if (widget.signOut != null)
              TextButton(
                onPressed: saving ? null : widget.signOut,
                child: const Text('Sign out'),
              ),
          ],
        ),
      ),
    );
  }
}
