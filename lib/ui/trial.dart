import 'package:flutter/material.dart';

import '../auth/trial_identity.dart';
import '../config/features.dart';
import 'auth_screen.dart';
import 'locale_controller.dart';
import 'paywall_sheet.dart';
import 'services_scope.dart';
import 'theme.dart';
import '../telemetry/telemetry.dart';

/// Opens "Create your account" over the app for a trial user. The trial
/// account becomes the real one (same uid). Then offers Premium when the
/// paywall is on. True when an account was created.
Future<bool> openCreateAccount(BuildContext context, {String reason = 'trial'}) async {
  Telemetry.instance.event('trial_sign_up_open', {'reason': reason});
  final created = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const AuthScreen(upgrade: true)),
  );
  if (created != true || !context.mounted) return false;
  if (Features.paywallEnabled && ServicesScope.of(context).premium != null) {
    await showPaywall(context, reason: 'trial_signed_up');
  }
  return true;
}

/// The trial's sends are used up: ask to create an account.
Future<void> showTrialEnded(BuildContext context) async {
  final l = context.l10n;
  Telemetry.instance.event('trial_used_up');
  final create = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.hourglass_bottom_rounded),
      title: Text(l.trialUsedUpTitle),
      content: Text(l.trialUsedUpBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.notNow)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.createAccount)),
      ],
    ),
  );
  if (create == true && context.mounted) await openCreateAccount(context, reason: 'used_up');
}

/// The strip at the top of Home during a trial: sends left, and the way out.
class TrialBanner extends StatelessWidget {
  const TrialBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return ValueListenableBuilder<int?>(
      valueListenable: s.drops.trialLeft,
      builder: (context, left, _) => Material(
        color: c.accentSoft,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
            child: Row(
              children: [
                Icon(Icons.timer_outlined, size: 18, color: c.accentStrong),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    l.trialBanner(left ?? TrialLimits.maxSends),
                    style: t.bodySmall?.copyWith(color: c.text),
                  ),
                ),
                TextButton(
                  onPressed: () => openCreateAccount(context, reason: 'banner'),
                  child: Text(l.createAccount),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
