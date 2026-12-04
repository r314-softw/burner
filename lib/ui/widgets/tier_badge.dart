import 'package:flutter/material.dart';

import '../../services/account_service.dart';
import '../locale_controller.dart';
import '../theme.dart';

/// The account's tier name: "Dev", "Free" or "Premium".
String tierLabel(BuildContext context, Tier tier) => switch (tier) {
  Tier.dev => context.l10n.tierDev,
  Tier.clientFree => context.l10n.tierFree,
  Tier.clientPaid => context.l10n.tierPremium,
};

/// A small tag with the account's tier, worn on the avatar ([compact]) or
/// shown next to the email in the account menu.
///
/// Free is a quiet outline, Premium the accent gradient, Dev the secondary
/// (Nearby) gradient.
class TierBadge extends StatelessWidget {
  const TierBadge({super.key, required this.tier, this.compact = false});

  final Tier tier;

  /// Smaller type and a ring in the page colour, to sit over the avatar.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final (Gradient? gradient, Color? fill, Color fg) = switch (tier) {
      Tier.dev => (c.secondaryGradient, null, c.onSecondary),
      Tier.clientPaid => (c.accentGradient, null, c.onAccent),
      Tier.clientFree => (null, c.surfaceRaised, c.textMuted),
    };
    final label = tierLabel(context, tier);
    return Container(
      key: ValueKey('tier-badge-${tier.id}'),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 8,
        vertical: compact ? 1 : 2,
      ),
      decoration: BoxDecoration(
        color: fill,
        gradient: gradient,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: compact
            ? Border.all(color: c.background, width: 1.5)
            : tier == Tier.clientFree
            ? Border.all(color: c.border)
            : null,
      ),
      child: Text(
        compact ? label.toUpperCase() : label,
        maxLines: 1,
        style: TextStyle(
          color: fg,
          fontSize: compact ? 8 : 11,
          height: 1.2,
          fontWeight: FontWeight.w700,
          letterSpacing: compact ? 0.4 : 0.2,
        ),
      ),
    );
  }
}
