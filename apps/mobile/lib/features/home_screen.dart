import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../build_features.dart';
import 'privacy_screen.dart';
import 'exercise_catalog_screen.dart';
import 'workout_controller.dart';
import 'workout_screen.dart';
import 'sync_provider.dart';
import '../sync/coordinator.dart';
import '../auth/auth_app.dart';
import '../auth/account_controller.dart';
import 'routine_screen.dart';
import 'workout_history.dart';
import 'exercise_progress.dart';
import 'internal_routine_access.dart';
import 'entry_preferences_screen.dart';
import 'account_preferences_screen.dart';
import '../sync/transport.dart';

enum _AccountAction { preferences, privacy, signIn, synchronize, signOut }

class HomeScreen extends ConsumerStatefulWidget {
  final bool syntheticFixture;
  final bool localRoutinesEnabled;
  const HomeScreen({
    super.key,
    this.syntheticFixture = true,
    this.localRoutinesEnabled = localRoutinesRequested,
  });
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  var destination = 0;
  var starting = false;
  var opening = false;
  var preparing = false;
  var startingRoutine = false;
  String? acknowledgedStart;
  String? startNotice;

  bool get routinesEnabled =>
      internalRoutineAccess(widget.localRoutinesEnabled);

  bool get trainingBusy => starting || opening || preparing || startingRoutine;

  Future<void> open(String id) async {
    if (opening) return;
    setState(() => opening = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => WorkoutScreen(sessionId: id)),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => startNotice = acknowledgedStart == id
              ? 'Workout saved on this device. It could not be opened. Use Resume workout or retry loading.'
              : 'The saved workout could not be opened. Retry from History.',
        );
      }
    } finally {
      if (mounted) {
        final current = ref.read(workoutsProvider);
        setState(() {
          opening = false;
          if (current.hasValue &&
              !current.hasError &&
              !current.isLoading &&
              !current.requireValue.any(
                (w) =>
                    w['aggregate_id'] == acknowledgedStart &&
                    w['status'] == 'active',
              )) {
            acknowledgedStart = null;
          }
        });
      }
    }
  }

  Future<void> retryTraining() async {
    await ref.read(workoutsProvider.notifier).refresh();
    if (mounted && !ref.read(workoutsProvider).hasError) {
      setState(() => startNotice = null);
    }
  }

  Future<void> routineStarted(String id, {bool openIfTraining = true}) async {
    if (!mounted) return;
    final target = ref.read(repositoryProvider);
    final shouldOpen = openIfTraining && destination == 0;
    setState(() {
      acknowledgedStart = id;
      startNotice = null;
      preparing = true;
    });
    try {
      await ref.read(workoutsProvider.notifier).refresh();
      if (!mounted || !identical(ref.read(repositoryProvider), target)) return;
      if (ref.read(workoutsProvider).hasError) {
        setState(
          () => startNotice = 'Workout saved on this device. Local training could not be reloaded. Retry to resume or view it.',
        );
        return;
      }
      if (shouldOpen && destination == 0) await open(id);
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  Future<void> manageRoutines() async {
    if (trainingBusy) return;
    final target = ref.read(repositoryProvider);
    setState(() => opening = true);
    String? id;
    late final MaterialPageRoute<String> route;
    route = MaterialPageRoute<String>(
      builder: (_) => RoutineScreen(
        onStartingChanged: (value) {
          if (mounted && identical(ref.read(repositoryProvider), target)) {
            setState(() => startingRoutine = value);
          }
        },
        onStarted: (id) async {
          if (!mounted || !identical(ref.read(repositoryProvider), target)) {
            return;
          }
          if (route.isCurrent) {
            Navigator.of(context).pop(id);
          } else {
            // Management was already dismissed while the transaction waited.
            // Its late acknowledgement must never pop a different route.
            await routineStarted(id, openIfTraining: false);
          }
        },
      ),
    );
    try {
      id = await Navigator.of(context).push<String>(route);
    } finally {
      if (mounted) setState(() => opening = false);
    }
    if (mounted &&
        identical(ref.read(repositoryProvider), target) &&
        id != null) {
      await routineStarted(id);
    }
  }

  Future<void> start({bool empty = false}) async {
    if (trainingBusy) return;
    final target = ref.read(repositoryProvider);
    setState(() => starting = true);
    try {
      final controller = ref.read(workoutsProvider.notifier);
      final id = await (empty ? controller.startEmpty() : controller.start());
      if (mounted &&
          identical(ref.read(repositoryProvider), target) &&
          ModalRoute.of(context)?.isCurrent == true &&
          destination == 0) {
        await open(id);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  Future<void> confirmSignOut(AccountController account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Sign out?'),
        content: const Text(
          'Your saved and pending training will stay locked to this account. Sign in to the same account to recover it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay signed in'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await account.signOut();
  }

  void openEntryPreferences() {
    if (trainingBusy) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const EntryPreferencesScreen()),
    );
  }

  void openAccountAction(AccountController account, _AccountAction action) {
    switch (action) {
      case _AccountAction.preferences:
        openEntryPreferences();
      case _AccountAction.privacy:
        Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => PrivacyScreen(account: account)),
        );
      case _AccountAction.signIn:
        showAccountDialog(context, account);
      case _AccountAction.synchronize:
        ref.read(syncCoordinatorProvider)?.synchronize(force: true);
      case _AccountAction.signOut:
        confirmSignOut(account);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workouts = ref.watch(workoutsProvider);
    final ownerRepository = ref.watch(repositoryProvider);
    final preferenceConflict =
        ref.watch(syncCoordinatorProvider)?.transport
            is TrainingPreferencesTransport &&
        ref.watch(accountPreferencesProvider).value?.conflicted == true;
    return Scaffold(
      appBar: AppBar(
        title: Text(['Train', 'History', 'Progress'][destination]),
        actions: [
          if (ref.watch(accountControllerProvider) case final account?) ...[
            if (!showcaseBuild)
              IconButton(
                tooltip: 'Entry preferences',
                icon: const Icon(Icons.tune),
                onPressed: trainingBusy ? null : openEntryPreferences,
              ),
            if (showcaseBuild)
              PopupMenuButton<_AccountAction>(
                tooltip: 'Account options',
                icon: const Icon(Icons.account_circle_outlined),
                onSelected: (action) => openAccountAction(account, action),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _AccountAction.preferences,
                    enabled: !trainingBusy,
                    child: const Text('Entry preferences'),
                  ),
                  const PopupMenuItem(
                    value: _AccountAction.privacy,
                    child: Text('Privacy'),
                  ),
                  const PopupMenuItem(
                    value: _AccountAction.signIn,
                    child: Text('Sign in to synchronize'),
                  ),
                  if (ref.read(syncCoordinatorProvider) != null)
                    const PopupMenuItem(
                      value: _AccountAction.synchronize,
                      child: Text('Retry synchronization'),
                    ),
                  const PopupMenuItem(
                    value: _AccountAction.signOut,
                    child: Text('Sign out'),
                  ),
                ],
              )
            else ...[
              IconButton(
                tooltip: 'Sign in to synchronize',
                icon: const Icon(Icons.account_circle_outlined),
                onPressed: () => showAccountDialog(context, account),
              ),
              IconButton(
                tooltip: 'Sign out',
                icon: const Icon(Icons.logout),
                onPressed: () => confirmSignOut(account),
              ),
            ],
          ],
          if (ref.watch(syncCoordinatorProvider) != null &&
              (!showcaseBuild || ref.watch(accountControllerProvider) == null))
            IconButton(
              tooltip: 'Retry synchronization',
              onPressed: () =>
                  ref.read(syncCoordinatorProvider)?.synchronize(force: true),
              icon: const Icon(Icons.sync),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: destination,
        onDestinationSelected: (index) => setState(() => destination = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fitness_center),
            label: 'Train',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            label: 'Progress',
          ),
        ],
      ),
      body: SafeArea(
        child: workouts.when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ref.watch(syncStatusProvider).value?.phase ==
                              SyncPhase.accountDisabled
                          ? 'This account was disabled remotely. Local training data has been removed.'
                          : startNotice ?? 'Local training could not be loaded. Check account access or local storage, then retry.',
                    ),
                    if (acknowledgedStart != null &&
                        ref.watch(syncStatusProvider).value?.phase !=
                            SyncPhase.accountDisabled)
                      OutlinedButton(
                        onPressed: trainingBusy
                            ? null
                            : () => open(acknowledgedStart!),
                        child: const Text('Open saved workout'),
                      ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: retryTraining,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          data: (items) => ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.syntheticFixture)
                const Text('Development fixture · synthetic account'),
              const SizedBox(height: 8),
              Text(
                'Workouts: ${ref.watch(syncStatusProvider).value?.label ?? 'Saved on this device'}',
              ),
              if (preferenceConflict)
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const AccountPreferencesScreen(),
                    ),
                  ),
                  child: const Text('Review account preference conflict'),
                ),
              const SizedBox(height: 24),
              if (items.any((w) => w['status'] == 'active')) ...[
                FilledButton.icon(
                  onPressed: trainingBusy
                      ? null
                      : () {
                          setState(() => destination = 0);
                          open(
                            items.firstWhere(
                                  (w) => w['status'] == 'active',
                                )['aggregate_id']
                                as String,
                          );
                        },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Resume workout'),
                ),
                const SizedBox(height: 24),
              ],
              if (destination == 0) ...[
                if (startNotice != null)
                  Semantics(liveRegion: true, child: Text(startNotice!)),
                if (showcaseBuild) ...[
                  OutlinedButton.icon(
                    onPressed: trainingBusy
                        ? null
                        : () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const ExerciseCatalogScreen.browse(),
                            ),
                          ),
                    icon: const Icon(Icons.fitness_center_outlined),
                    label: const Text('Exercise library'),
                  ),
                  const SizedBox(height: 16),
                ],
                if (routinesEnabled) ...[
                  OutlinedButton.icon(
                    onPressed: trainingBusy ? null : manageRoutines,
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: const Text('My routines'),
                  ),
                  const SizedBox(height: 16),
                  RoutineLibrary(
                    inline: true,
                    firstWorkout: items.isEmpty,
                    enabled: !trainingBusy,
                    onStartingChanged: (value) {
                      if (mounted &&
                          identical(
                            ref.read(repositoryProvider),
                            ownerRepository,
                          )) {
                        setState(() => startingRoutine = value);
                      }
                    },
                    onStarted: (id) async {
                      if (mounted &&
                          identical(
                            ref.read(repositoryProvider),
                            ownerRepository,
                          )) {
                        await routineStarted(id);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                if (!routinesEnabled) ...[
                  Text(
                    'Make every set count.',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Record your training on this device, even offline.',
                  ),
                  const SizedBox(height: 24),
                ],
                if (ref.watch(structuralWorkoutEditingProvider) &&
                    !items.any((w) => w['status'] == 'active')) ...[
                  FilledButton.icon(
                    onPressed: trainingBusy ? null : () => start(empty: true),
                    icon: const Icon(Icons.add),
                    label: const Text('Start empty workout'),
                  ),
                  const SizedBox(height: 16),
                ],
                if (widget.syntheticFixture)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Upper body',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          const Text('Barbell bench press · 3 working sets'),
                          const SizedBox(height: 8),
                          const Text(
                            'Template suggestion: 60 kg × 5 · 2 min rest',
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed:
                                  starting ||
                                      items.any((w) => w['status'] == 'active')
                                  ? null
                                  : start,
                              child: Text(
                                starting ? 'Saving…' : 'Start workout',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ] else if (destination == 1) ...[
                WorkoutHistory(workouts: items, onOpen: open),
              ] else ...[
                ExerciseProgress(onOpenWorkout: open),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
