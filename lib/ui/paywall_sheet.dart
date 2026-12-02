import 'package:flutter/material.dart';

import '../config/features.dart';
import 'locale_controller.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';

/// Placeholder paywall: "coming soon", no payment code yet. Only shown when
/// [Features.paywallEnabled] is on; otherwise users just see the limit message.
Future<void> showPaywall(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final l = context.l10n;
      final t = Theme.of(context).textTheme;
      final c = BurnerColors.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.xl,
            Space.sm,
            Space.xl,
            Space.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconBadge(Icons.workspace_premium_rounded, size: 56),
              const SizedBox(height: Space.lg),
              Text(
                l.paywallTitle,
                style: t.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.sm),
              Text(
                l.paywallBody,
                style: t.bodyMedium?.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.xl),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.done),
              ),
            ],
          ),
        ),
      );
    },
  );
}
