import 'package:flutter/material.dart';

import '../auth/account_controller.dart';
import 'privacy_actions.dart';

enum _PrivacySection { export, deletion }

class PrivacyScreen extends StatefulWidget {
  final AccountController account;
  const PrivacyScreen({super.key, required this.account});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool busy = false;
  bool codeSent = false;
  _PrivacySection? section;
  String? message;
  final code = TextEditingController();

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> run(
    _PrivacySection target,
    Future<String?> Function() action,
  ) async {
    if (busy) return;
    setState(() {
      busy = true;
      section = target;
      message = null;
    });
    try {
      final result = await action();
      if (mounted) setState(() => message = result);
    } catch (error) {
      if (mounted) setState(() => message = privacyFailure(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export({required bool synchronized}) =>
      run(_PrivacySection.export, () async {
        final account = widget.account;
        final selected = account.local;
        if (selected == null) return 'Sign in to export your training.';
        final document = await collectPrivacyExport(
          selected.repository,
          account.coordinator,
          synchronized: synchronized,
        );
        if (!mounted || !identical(account.local, selected)) return null;
        return await savePrivacyExport(document)
            ? 'Training export saved.'
            : 'Export canceled. No file was saved.';
      });

  Future<void> confirmDeletion() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Permanently delete your account training?'),
        content: const Text(
          'This erases your Daily Motion training and blocks account access. '
          'Other devices apply the deletion when they connect. '
          'Sign-in identity cleanup is handled separately by the showcase operator.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete account training'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await run(_PrivacySection.deletion, () async {
      await widget.account.eraseAccountWithCode(code.text.trim());
      return 'Training erased. Provider identity cleanup is pending.';
    });
  }

  Widget feedback(_PrivacySection target) {
    if (section != target) return const SizedBox.shrink();
    if (busy) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(
          semanticsLabel: target == _PrivacySection.export
              ? 'Preparing training export'
              : 'Processing account deletion',
        ),
      );
    }
    final value = message;
    return value == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Semantics(liveRegion: true, child: Text(value)),
          );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Export training',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            feedback(_PrivacySection.export),
            OutlinedButton(
              onPressed: busy ? null : () => export(synchronized: false),
              child: const Text('Export this device'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => export(synchronized: true),
              child: const Text('Export account and this device'),
            ),
            const Text('Account export requires a connection.'),
            const Text(
              'Exports can include unsynced changes and private notes. '
              'Keep your file private.',
            ),
            const SizedBox(height: 24),
            Text(
              'Delete account',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text(
              'Connect and verify your email before requesting deletion.',
            ),
            feedback(_PrivacySection.deletion),
            if (codeSent)
              TextField(
                controller: code,
                decoration: const InputDecoration(labelText: 'Email code'),
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                enabled: !busy,
                onChanged: (_) => setState(() {}),
              ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => run(_PrivacySection.deletion, () async {
                      await widget.account.requestDeletionCode();
                      if (mounted) setState(() => codeSent = true);
                      return 'Check your email for a verification code.';
                    }),
              child: Text(
                codeSent ? 'Send another code' : 'Send verification code',
              ),
            ),
            if (codeSent)
              FilledButton(
                onPressed:
                    busy || !RegExp(r'^\d{6}$').hasMatch(code.text.trim())
                    ? null
                    : confirmDeletion,
                child: const Text('Review account deletion'),
              ),
          ],
        ),
      ),
    ),
  );
}
