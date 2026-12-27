import 'package:flutter/material.dart';

import '../domain/workout.dart';

class SubstitutionReasonDialog extends StatefulWidget {
  const SubstitutionReasonDialog({
    super.key,
    required this.original,
    required this.replacement,
  });

  final String original;
  final String replacement;

  @override
  State<SubstitutionReasonDialog> createState() =>
      _SubstitutionReasonDialogState();
}

class _SubstitutionReasonDialogState extends State<SubstitutionReasonDialog> {
  final reason = TextEditingController();
  String? error;

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  void submit() {
    final value = reason.text.trim();
    try {
      validateSubstitutionReason(value);
    } on WorkoutValidation catch (failure) {
      setState(() => error = failure.message);
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Substitute exercise?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Use ${widget.replacement} in place of ${widget.original}. Recorded sets and drafts stay with the original exercise.',
        ),
        TextField(
          controller: reason,
          decoration: InputDecoration(
            labelText: 'Reason for substitution',
            errorText: error,
          ),
          maxLength: correctionReasonLimit,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: submit, child: const Text('Substitute')),
    ],
  );
}
