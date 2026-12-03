import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../billing/payment_gateway.dart';
import '../billing/plans_config.dart';
import '../config/features.dart';
import 'locale_controller.dart';
import 'services_scope.dart';
import 'theme.dart';
import 'widgets/ui_kit.dart';
import '../telemetry/telemetry.dart';

/// The plans sheet: the paid plan's name, features and prices from
/// `config/plans.env.json`, with a button per price that opens the payment
/// gateway's checkout. Without prices or checkout links it says "coming soon".
/// Only shown when [Features.paywallEnabled] is on.
Future<void> showPaywall(
  BuildContext context, {
  PlansConfig? config,
  PaymentGateway? gateway,
  String reason = 'menu',
}) {
  final plans = config ?? PlansConfig.fromEnvironment;
  final pay = gateway ?? gatewayFor(plans);
  Telemetry.instance.event('paywall_view', {'reason': reason});
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _PlansSheet(plans: plans, gateway: pay),
  );
}

/// "R$ 19,90 / month", in the user's language.
String priceLabel(BuildContext context, PlansConfig plans, PriceOption option) {
  final l = context.l10n;
  final price = NumberFormat.simpleCurrency(
    locale: Localizations.localeOf(context).toLanguageTag(),
    name: plans.currency,
  ).format(option.amount);
  return switch (option.interval) {
    BillingInterval.month => l.pricePerMonth(price),
    BillingInterval.year => l.pricePerYear(price),
  };
}

class _PlansSheet extends StatelessWidget {
  const _PlansSheet({required this.plans, required this.gateway});

  final PlansConfig plans;
  final PaymentGateway gateway;

  Future<void> _buy(BuildContext context, PriceOption option) async {
    final l = context.l10n;
    final user = ServicesScope.of(context).auth.user;
    if (user == null) return;
    // GA4's recommended event, so it can be a key event (conversion).
    Telemetry.instance.event('begin_checkout', {
      'currency': plans.currency,
      'value': option.amount,
      'interval': option.interval.name,
    });
    final opened = await gateway.checkout(option, Buyer(uid: user.uid, email: user.email));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    showMessage(context, opened ? l.checkoutOpened : l.checkoutFailed, error: !opened);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: IconBadge(Icons.workspace_premium_rounded, size: 56)),
            const SizedBox(height: Space.lg),
            Text(
              plans.onSale ? plans.paidName : l.paywallTitle,
              style: t.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Space.sm),
            if (plans.paidFeatures.isNotEmpty)
              for (final f in plans.paidFeatures)
                Padding(
                  padding: const EdgeInsets.only(top: Space.xs),
                  child: Row(
                    children: [
                      Icon(Icons.check_rounded, size: 16, color: c.success),
                      const SizedBox(width: Space.sm),
                      Expanded(child: Text(f, style: t.bodyMedium)),
                    ],
                  ),
                )
            else
              Text(
                l.paywallBody,
                style: t.bodyMedium?.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: Space.xl),
            for (final option in plans.prices) ...[
              FilledButton(
                onPressed: option.purchasable ? () => _buy(context, option) : null,
                child: Text(priceLabel(context, plans, option)),
              ),
              const SizedBox(height: Space.sm),
            ],
            if (!plans.onSale)
              Text(
                l.paywallSoon,
                style: t.bodySmall?.copyWith(color: c.textMuted),
                textAlign: TextAlign.center,
              ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.close),
            ),
          ],
        ),
      ),
    );
  }
}
