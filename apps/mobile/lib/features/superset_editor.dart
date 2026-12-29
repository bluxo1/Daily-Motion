import 'package:flutter/material.dart';

import '../domain/workout.dart';

String supersetMembers(Json group, List<Json> exercises) {
  final names = {
    for (final (index, exercise) in exercises.indexed)
      exercise['session_exercise_id']:
          '${exercise['name']} (exercise ${index + 1})',
  };
  return (group['exercise_ids'] as List).map((id) => names[id]!).join(' → ');
}

class SupersetEditor extends StatefulWidget {
  const SupersetEditor({
    super.key,
    required this.exercises,
    required this.groups,
  });

  final List<Json> exercises;
  final List<Json> groups;

  @override
  State<SupersetEditor> createState() => _SupersetEditorState();
}

class _SupersetEditorState extends State<SupersetEditor> {
  late final groups = widget.groups.map(copyJson).toList();

  Future<void> edit([int? index]) async {
    final assigned = {
      for (final (i, group) in groups.indexed)
        if (i != index) ...(group['exercise_ids'] as List),
    };
    final result = await Navigator.of(context).push<Json>(
      MaterialPageRoute(
        builder: (_) => _SupersetGroupScreen(
          group: index == null ? null : groups[index],
          exercises: widget.exercises,
          assigned: assigned,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (index == null) {
        groups.add(result);
      } else {
        groups[index] = result;
      }
    });
  }

  void move(int index, int offset) {
    setState(() {
      final group = groups.removeAt(index);
      groups.insert(index + offset, group);
    });
  }

  @override
  Widget build(BuildContext context) {
    final assignedCount = groups.fold<int>(
      0,
      (sum, g) => sum + (g['exercise_ids'] as List).length,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Supersets')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (index, group) in groups.indexed)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Superset ${index + 1}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(supersetMembers(group, widget.exercises)),
                      Text('${group['rest_seconds']} seconds of round rest'),
                      Wrap(
                        children: [
                          IconButton(
                            tooltip: 'Edit superset ${index + 1}',
                            onPressed: () => edit(index),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Move superset ${index + 1} earlier',
                            onPressed: index == 0
                                ? null
                                : () => move(index, -1),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                          IconButton(
                            tooltip: 'Move superset ${index + 1} later',
                            onPressed: index == groups.length - 1
                                ? null
                                : () => move(index, 1),
                            icon: const Icon(Icons.arrow_downward),
                          ),
                          IconButton(
                            tooltip: 'Remove superset ${index + 1}',
                            onPressed: () =>
                                setState(() => groups.removeAt(index)),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            OutlinedButton(
              onPressed: widget.exercises.length - assignedCount < 2
                  ? null
                  : edit,
              child: const Text('Add superset'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, groups),
              child: const Text('Apply supersets'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupersetGroupScreen extends StatefulWidget {
  const _SupersetGroupScreen({
    required this.group,
    required this.exercises,
    required this.assigned,
  });

  final Json? group;
  final List<Json> exercises;
  final Set<Object?> assigned;

  @override
  State<_SupersetGroupScreen> createState() => _SupersetGroupScreenState();
}

class _SupersetGroupScreenState extends State<_SupersetGroupScreen> {
  late final members = List<String>.of(
    (widget.group?['exercise_ids'] as List? ?? const []).cast<String>(),
  );
  late final rest = TextEditingController(
    text: (widget.group?['rest_seconds'] ?? 60).toString(),
  );
  String? error;

  @override
  void dispose() {
    rest.dispose();
    super.dispose();
  }

  void save() {
    final seconds = int.tryParse(rest.text.trim());
    if (members.length < 2 ||
        seconds == null ||
        seconds < 0 ||
        seconds > 3600) {
      setState(
        () => error =
            'Choose at least two exercises and enter 0 to 3600 seconds.',
      );
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'exercise_ids': members.toList(),
      'rest_seconds': seconds,
    });
  }

  @override
  Widget build(BuildContext context) {
    final names = {
      for (final (index, exercise) in widget.exercises.indexed)
        exercise['session_exercise_id'] as String:
            '${exercise['name']} (exercise ${index + 1})',
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.group == null ? 'Add superset' : 'Edit superset'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Round order'),
            for (final (index, id) in members.indexed)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(names[id]!),
                  Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Move ${names[id]} earlier',
                        onPressed: index == 0
                            ? null
                            : () => setState(
                                () => members.insert(
                                  index - 1,
                                  members.removeAt(index),
                                ),
                              ),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      IconButton(
                        tooltip: 'Move ${names[id]} later',
                        onPressed: index + 1 == members.length
                            ? null
                            : () => setState(
                                () => members.insert(
                                  index + 1,
                                  members.removeAt(index),
                                ),
                              ),
                        icon: const Icon(Icons.arrow_downward),
                      ),
                      IconButton(
                        tooltip: 'Remove ${names[id]} from superset',
                        onPressed: () =>
                            setState(() => members.removeAt(index)),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ],
              ),
            for (final entry in names.entries)
              if (!members.contains(entry.key) &&
                  !widget.assigned.contains(entry.key))
                TextButton(
                  onPressed: () => setState(() => members.add(entry.key)),
                  child: Text('Add ${entry.value}'),
                ),
            TextField(
              controller: rest,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Round rest (seconds)',
              ),
            ),
            if (error != null) Semantics(liveRegion: true, child: Text(error!)),
            FilledButton(onPressed: save, child: const Text('Save superset')),
          ],
        ),
      ),
    );
  }
}
