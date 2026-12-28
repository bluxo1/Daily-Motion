import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/workout_repository.dart';
import '../domain/workout.dart';
import 'workout_controller.dart';

final _workoutNote = FutureProvider.autoDispose.family<WorkoutNote, String>(
  (ref, id) => ref.watch(repositoryProvider).readWorkoutNote(id),
);

class WorkoutNoteSection extends ConsumerWidget {
  final String sessionId;

  const WorkoutNoteSection({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(_workoutNote(sessionId))
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const SizedBox.shrink(),
          error: (_, _) => Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => ref.invalidate(_workoutNote(sessionId)),
              child: const Text('Retry loading private note'),
            ),
          ),
          data: (note) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note.body case final body?)
                Text(body, maxLines: 3, overflow: TextOverflow.ellipsis),
              TextButton(
                child: Text(
                  note.body == null ? 'Add private note' : 'Edit private note',
                ),
                onPressed: () async {
                  final repository = ref.read(repositoryProvider);
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => _WorkoutNoteEditor(
                        repository: repository,
                        sessionId: sessionId,
                        note: note,
                      ),
                    ),
                  );
                  if (context.mounted) {
                    ref.invalidate(_workoutNote(sessionId));
                  }
                },
              ),
            ],
          ),
        );
  }
}

class _WorkoutNoteEditor extends ConsumerStatefulWidget {
  final WorkoutRepository repository;
  final String sessionId;
  final WorkoutNote note;

  const _WorkoutNoteEditor({
    required this.repository,
    required this.sessionId,
    required this.note,
  });

  @override
  ConsumerState<_WorkoutNoteEditor> createState() => _WorkoutNoteEditorState();
}

class _WorkoutNoteEditorState extends ConsumerState<_WorkoutNoteEditor> {
  late final _text = TextEditingController(text: widget.note.body);
  late WorkoutNote _reviewed = widget.note;
  bool _saving = false;
  bool _showSaved = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving ||
        !identical(ref.read(repositoryProvider), widget.repository)) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      try {
        await widget.repository.saveWorkoutNote(
          widget.sessionId,
          _text.text,
          _reviewed.revision,
        );
      } on WorkoutNoteChanged {
        final latest = await widget.repository.readWorkoutNote(
          widget.sessionId,
        );
        if (mounted) {
          setState(() {
            _reviewed = latest;
            _showSaved = true;
          });
        }
        return;
      }
      if (mounted) Navigator.of(context).pop();
    } on WorkoutValidation catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save your note. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = identical(
      ref.watch(repositoryProvider),
      widget.repository,
    );
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Private workout note')),
        body: SafeArea(
          child: available
              ? Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Stored on this device. Clear the field and save to remove the note.',
                            ),
                            const SizedBox(height: 16),
                            if (_showSaved) ...[
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  'The saved note changed. Review it before saving your edit.\n'
                                  'Saved note: ${_reviewed.body ?? 'Empty'}',
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            TextField(
                              controller: _text,
                              enabled: !_saving,
                              minLines: 4,
                              maxLines: 8,
                              keyboardType: TextInputType.multiline,
                              decoration: const InputDecoration(
                                labelText: 'Workout note',
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text('Up to $workoutNoteLimit characters'),
                            if (_error case final error?)
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  error,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: OverflowBar(
                        spacing: 8,
                        alignment: MainAxisAlignment.end,
                        overflowAlignment: OverflowBarAlignment.end,
                        children: [
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            child: Text(
                              _saving
                                  ? 'Saving'
                                  : _showSaved
                                  ? 'Save my edit'
                                  : 'Save note',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : const Center(child: Text('This workout is unavailable.')),
        ),
      ),
    );
  }
}
