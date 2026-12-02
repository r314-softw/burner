import 'package:flutter/material.dart';

import '../services/account_deletion.dart';
import '../services/firestore_client.dart';
import 'errors.dart';
import 'locale_controller.dart';
import 'services_scope.dart';
import 'theme.dart';

/// Asks for the password and deletes the account with all its data.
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

  Future<void> _delete() async {
    if (_password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.deletion.run(_password.text);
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
    return AlertDialog(
      title: Text(l.deleteAccountTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.deleteAccountBody),
          const SizedBox(height: Space.lg),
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
          style: FilledButton.styleFrom(backgroundColor: c.danger, foregroundColor: Colors.white),
          onPressed: _busy ? null : _delete,
          child: _busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(l.deleteAccount),
        ),
      ],
    );
  }
}
