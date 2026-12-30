import 'package:flutter/material.dart';

import '../auth/account_controller.dart';
import 'privacy_actions.dart';

class PrivacyScreen extends StatefulWidget {
  final AccountController account;
  const PrivacyScreen({super.key, required this.account});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool busy = false;
  bool codeSent = false;
  String? message;
  final code = TextEditingController();

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> run(Future<String?> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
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

  Future<void> export({required bool synchronized}) => run(() async {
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
    await run(() async {
      await widget.account.eraseAccountWithCode(code.text.trim());
      return 'Training erased. Provider identity cleanup is pending.';
    });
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
            const Text(
              'Save a JSON copy to a location you choose. Device exports can '
              'include pending changes and private notes. Keep the file private.',
            ),
            OutlinedButton(
              onPressed: busy ? null : () => export(synchronized: false),
              child: const Text('Export this device'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => export(synchronized: true),
              child: const Text('Export account and this device'),
            ),
            const Text('Account export requires a connection.'),
            const SizedBox(height: 24),
            Text(
              'Delete account',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text(
              'Connect and verify your email before requesting deletion.',
            ),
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
                  : () => run(() async {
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
            if (busy) const LinearProgressIndicator(),
            if (message case final value?)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Semantics(liveRegion: true, child: Text(value)),
              ),
          ],
        ),
      ),
    ),
  );
}
