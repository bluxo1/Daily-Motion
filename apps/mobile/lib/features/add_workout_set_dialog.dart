import 'package:flutter/material.dart';

class AddWorkoutSetDialog extends StatefulWidget {
  const AddWorkoutSetDialog({super.key, required this.exerciseName});

  final String exerciseName;

  @override
  State<AddWorkoutSetDialog> createState() => _AddWorkoutSetDialogState();
}

class _AddWorkoutSetDialogState extends State<AddWorkoutSetDialog> {
  String classification = 'working';
  String purpose = 'regular';

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('Add set to ${widget.exerciseName}'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(labelText: 'Set class'),
          initialValue: classification,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'working', child: Text('Working')),
            DropdownMenuItem(value: 'warmup', child: Text('Warm-up')),
          ],
          onChanged: (value) => setState(() => classification = value!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(labelText: 'Set purpose'),
          initialValue: purpose,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'regular', child: Text('Regular')),
            DropdownMenuItem(value: 'top', child: Text('Top')),
            DropdownMenuItem(value: 'backoff', child: Text('Back-off')),
          ],
          onChanged: (value) => setState(() => purpose = value!),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, (
          classification: classification,
          purpose: purpose,
        )),
        child: const Text('Add set'),
      ),
    ],
  );
}
