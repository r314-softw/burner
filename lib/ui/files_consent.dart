import 'package:flutter/material.dart';

import 'errors.dart';
import 'locale_controller.dart';
import 'services_scope.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// Before the user's first send: explains how what they send is handled
/// and records their agreement (`users/{uid}.filesConsentVersion` + server
/// time). True when they may send. Without an AccountService (tests) it
/// doesn't ask.
Future<bool> ensureFilesConsent(BuildContext context) async {
  final account = ServicesScope.of(context).account;
  if (account == null) return true;
  final l = context.l10n;
  try {
    final profile = await account.load();
    if (profile.acceptedFilesConsent) return true;
  } catch (e) {
    if (context.mounted) showMessage(context, describeError(e, l), error: true);
    return false;
  }
  if (!context.mounted) return false;
  final agreed = await showDialog<bool>(
    context: context,
    builder: (_) => const _FilesConsentDialog(),
  );
  if (agreed != true || !context.mounted) return false;
  try {
    await account.acceptFilesConsent();
    return true;
  } catch (e) {
    if (context.mounted) showMessage(context, describeError(e, l), error: true);
    return false;
  }
}

class _FilesConsentDialog extends StatelessWidget {
  const _FilesConsentDialog();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: Space.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(icon, size: 32, tone: PillTone.neutral),
              const SizedBox(width: Space.md),
              Expanded(child: Text(text, style: t.bodyMedium)),
            ],
          ),
        );
    return AlertDialog(
      title: Text(l.filesConsentTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.filesConsentIntro, style: t.bodyMedium?.copyWith(color: c.textMuted)),
              point(Icons.cloud_upload_outlined, l.filesConsentStored),
              point(Icons.timer_outlined, l.filesConsentDeleted),
              point(Icons.lock_outline_rounded, l.filesConsentAccess),
              point(Icons.verified_user_outlined, l.filesConsentRights),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l.filesConsentAgree),
        ),
      ],
    );
  }
}
