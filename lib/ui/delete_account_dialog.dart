import 'package:flutter/material.dart';

import '../services/account_deletion.dart';
import '../services/auth_service.dart';
import '../services/firestore_client.dart';
import 'errors.dart';
import 'locale_controller.dart';
import 'services_scope.dart';
import 'theme.dart';

/// Asks for the password (or a fresh Google sign-in, for Google accounts)
/// and deletes the account with all its data.
Future<void> showDeleteAccountDialog(BuildContext context) async {
  final scope = ServicesScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final deleted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DeleteAccountDialog(
      deletion: AccountDeletion(
        auth: scope.auth,
        drops: scope.drops,
        firestore: FirestoreClient(scope.config, scope.auth.idToken),
      ),
    ),
  );
  if (deleted == true) {
    messenger.showSnackBar(SnackBar(content: Text(l.accountDeleted)));
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.deletion});

  final AccountDeletion deletion;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  bool get _google => widget.deletion.auth.user?.provider == AuthProvider.google;

  Future<void> _delete() async {
    final String? googleToken;
    if (_google) {
      final source = ServicesScope.of(context).google;
      final l = context.l10n;
      try {
        googleToken = await source?.signIn();
      } catch (_) {
        if (mounted) setState(() => _error = l.errGoogleFailed);
        return;
      }
      if (googleToken == null) {
        if (mounted && source == null) setState(() => _error = l.errGoogleFailed);
        return;
      }
    } else {
      if (_password.text.isEmpty) return;
      googleToken = null;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (googleToken != null) {
        await widget.deletion.runWithGoogle(googleToken);
      } else {
        await widget.deletion.run(_password.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = describeError(e, context.l10n);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BurnerColors.of(context);
    final onDanger = Theme.of(context).colorScheme.onError;
    return AlertDialog(
      title: Text(l.deleteAccountTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.deleteAccountBody),
          const SizedBox(height: Space.lg),
          if (_google) ...[
            Text(l.deleteGoogleHint, style: TextStyle(color: c.textMuted)),
            if (_error != null) ...[
              const SizedBox(height: Space.sm),
              Text(_error!, style: TextStyle(color: c.danger)),
            ],
          ] else
            TextField(
              controller: _password,
              enabled: !_busy,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(labelText: l.password, errorText: _error),
              onSubmitted: (_) => _delete(),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: c.danger, foregroundColor: onDanger),
          onPressed: _busy ? null : _delete,
          child: _busy
              ? SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: onDanger),
                )
              : Text(_google ? l.deleteConfirmWithGoogle : l.deleteAccount),
        ),
      ],
    );
  }
}
