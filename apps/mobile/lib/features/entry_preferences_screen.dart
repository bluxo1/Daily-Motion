import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workout_repository.dart';
import '../domain/entry_preferences.dart';
import '../sync/coordinator.dart';
import '../sync/transport.dart';
import 'account_preferences_screen.dart';
import 'sync_provider.dart';
import 'workout_controller.dart';

class EntryPreferencesScreen extends ConsumerWidget {
  const EntryPreferencesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(repositoryProvider);
    // This route observes disable even when the training home is offstage.
    if (ref.watch(syncStatusProvider).value?.phase ==
        SyncPhase.accountDisabled) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entry preferences')),
        body: const Center(
          child: Text('This account is unavailable. Return to sign in.'),
        ),
      );
    }
    return _PreferencesEditor(
      key: ObjectKey(repository),
      repository: repository,
      accountAvailable:
          ref.watch(syncCoordinatorProvider)?.transport
              is TrainingPreferencesTransport,
    );
  }
}

class _PreferencesEditor extends StatefulWidget {
  final WorkoutRepository repository;
  final bool accountAvailable;
  const _PreferencesEditor({
    super.key,
    required this.repository,
    required this.accountAvailable,
  });
  @override
  State<_PreferencesEditor> createState() => _PreferencesEditorState();
}

class _PreferencesEditorState extends State<_PreferencesEditor> {
  LocalEntryPreferences? saved;
  String? unit, scale, focus, notice;
  bool loading = true, saving = false, leaving = false, reading = false;
  bool get dirty =>
      saved != null &&
      (unit != saved!.unit ||
          scale != saved!.effortScale ||
          focus != saved!.focus);
  @override
  void initState() {
    super.initState();
    read();
  }

  Future<void> read() async {
    if (reading || saving || !mounted) return;
    reading = true;
    setState(() {
      loading = true;
      notice = null;
    });
    try {
      final value = await widget.repository.entryPreferences();
      if (!mounted) return;
      setState(() {
        saved = value;
        unit = value.unit;
        scale = value.effortScale;
        focus = value.focus;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          saved = null;
          notice = 'Preferences could not be loaded. Existing training is still available. Retry or return to training.';
        });
      }
    } finally {
      reading = false;
      if (mounted) setState(() => loading = false);
    }
  }

  Future<bool> confirmDiscard() async {
    var decisionMade = false;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Discard unsaved selections?'),
            content: const Text(
              'Only the unsaved selections on this screen will be discarded. Saved training stays the same.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  if (decisionMade) return;
                  decisionMade = true;
                  Navigator.pop(context, false);
                },
                child: const Text('Keep editing'),
              ),
              TextButton(
                onPressed: () {
                  if (decisionMade) return;
                  decisionMade = true;
                  Navigator.pop(context, true);
                },
                child: const Text('Discard selections'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> save() async {
    if (saving || loading || !dirty) return;
    setState(() {
      saving = true;
      notice = null;
    });
    try {
      final result = await widget.repository.saveLocalEntryPreferences(
        expectedRevision: saved!.revision,
        unit: unit,
        effortScale: scale,
        focus: focus,
      );
      if (!mounted) return;
      setState(() {
        saved = result;
        notice = 'Saved on this device.';
      });
    } on EntryPreferenceConflict {
      if (mounted) {
        setState(
          () => notice = 'Saved preferences changed while you were editing. Your selections are still here. Reload saved values to review before saving again.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => notice = 'Save could not be confirmed. Your selections are still here. Retry or reload saved values to check.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget choice(
    String label,
    String? value,
    Map<String, String> options,
    ValueChanged<String?> changed,
  ) => DropdownButtonFormField<String>(
    key: ValueKey((label, saved?.revision)),
    initialValue: value ?? '',
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      const DropdownMenuItem(value: '', child: Text('Not set')),
      for (final option in options.entries)
        DropdownMenuItem(value: option.key, child: Text(option.value)),
    ],
    onChanged: saving
        ? null
        : (next) => setState(() {
            changed(next == '' ? null : next);
            notice = null;
          }),
  );

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !dirty || saving || leaving,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop || leaving) return;
      if (await confirmDiscard() && context.mounted) {
        setState(() => leaving = true);
        Navigator.of(context).pop();
      }
    },
    child: Scaffold(
      appBar: AppBar(title: const Text('Entry preferences')),
      body: SafeArea(
        child: loading
            ? const Center(child: Text('Loading preferences…'))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.accountAvailable)
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const AccountPreferencesScreen(),
                        ),
                      ),
                      child: const Text('Account preferences'),
                    ),
                  const Text(
                    'Settings for this account on this device. Not synchronized. Choose settings again on another device.',
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Units and effort scale apply only to blank new entries. Existing sets, prescriptions, corrections and open drafts keep their values and conventions.',
                  ),
                  const SizedBox(height: 16),
                  if (saved != null) ...[
                    choice('Default load unit', unit, {
                      'kg': 'Kilograms (kg)',
                      'lb': 'Pounds (lb)',
                    }, (v) => unit = v),
                    const SizedBox(height: 16),
                    choice('Training focus', focus, {
                      'strength': 'Strength',
                      'hypertrophy': 'Hypertrophy',
                    }, (v) => focus = v),
                    const Text(
                      'Focus does not generate a program or change saved training.',
                    ),
                    const SizedBox(height: 16),
                    choice('Default effort scale', scale, {
                      'rir': 'RIR',
                      'rpe': 'RPE',
                    }, (v) => scale = v),
                    const Text(
                      'RIR means repetitions in reserve; RPE means perceived exertion. Selecting a scale does not record an effort value.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: saving || !dirty ? null : save,
                      child: Text(saving ? 'Saving…' : 'Save on this device'),
                    ),
                  ],
                  if (notice != null)
                    Semantics(liveRegion: true, child: Text(notice!)),
                  if (saved == null)
                    TextButton(
                      onPressed: read,
                      child: const Text('Retry preferences'),
                    ),
                  if (saved != null)
                    TextButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (!dirty || await confirmDiscard()) {
                                if (mounted) await read();
                              }
                            },
                      child: const Text('Reload saved preferences'),
                    ),
                ],
              ),
      ),
    ),
  );
}
