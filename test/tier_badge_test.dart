import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/services/account_service.dart';
import 'package:burner/ui/theme.dart';
import 'package:burner/ui/widgets/tier_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  theme: BurnerTheme.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('names each tier', (tester) async {
    for (final (tier, label) in [
      (Tier.dev, 'Dev'),
      (Tier.clientFree, 'Free'),
      (Tier.clientPaid, 'Premium'),
    ]) {
      await tester.pumpWidget(_host(TierBadge(tier: tier)));
      expect(find.text(label), findsOneWidget, reason: tier.name);
    }
  });

  testWidgets('the avatar badge is upper case and translated', (tester) async {
    await tester.pumpWidget(_host(
      const TierBadge(tier: Tier.clientFree, compact: true),
      locale: const Locale('pt'),
    ));
    expect(find.text('GRÁTIS'), findsOneWidget);
  });

  testWidgets('Premium and Dev look different from Free', (tester) async {
    BoxDecoration decoration(Tier tier) => tester
        .widget<Container>(find.byKey(ValueKey('tier-badge-${tier.id}')))
        .decoration! as BoxDecoration;

    await tester.pumpWidget(_host(const TierBadge(tier: Tier.clientFree)));
    final free = decoration(Tier.clientFree);
    await tester.pumpWidget(_host(const TierBadge(tier: Tier.clientPaid)));
    final paid = decoration(Tier.clientPaid);
    await tester.pumpWidget(_host(const TierBadge(tier: Tier.dev)));
    final dev = decoration(Tier.dev);

    expect(free.gradient, isNull);
    expect(paid.gradient, isNotNull);
    expect(dev.gradient, isNotNull);
    expect(dev.gradient, isNot(paid.gradient));
  });
}
