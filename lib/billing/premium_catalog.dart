/// Peteca Premium: what can be bought, for how long and for how much.
///
/// A plan is prepaid (one charge, no renewal) and raises the size of a
/// single drop to [PremiumPlan.dropMb]. It also unlocks Dropmail.
///
/// Keep in sync with `functions/catalog.js`, which is what actually charges
/// (the app only shows these prices; AbacatePay products and Google Play
/// in-app products use the same ids).
library;

/// One thing to buy: a drop size for a number of months.
class PremiumPlan {
  const PremiumPlan({
    required this.dropMb,
    required this.months,
    required this.cents,
  });

  /// Largest total size of one drop, in MB.
  final int dropMb;

  /// How long the plan lasts once paid.
  final int months;

  /// Price in centavos (BRL).
  final int cents;

  /// `premium_80_3m`: the AbacatePay product externalId and the Google Play
  /// product id.
  String get id => 'premium_${dropMb}_${months}m';

  double get amount => cents / 100;

  /// Price per month, for "R$ 4,97/month" hints.
  double get monthlyAmount => amount / months;

  @override
  String toString() => id;
}

class PremiumCatalog {
  const PremiumCatalog._();

  static const currency = 'BRL';

  /// Drop sizes on sale, smallest first.
  static const levels = [80, 150, 250];

  /// Plan lengths in months.
  static const durations = [3, 6, 12];

  /// 3 months is the base price; 6 months is about 12% off and a year about
  /// 25% off two and four 3-month plans.
  static const plans = [
    PremiumPlan(dropMb: 80, months: 3, cents: 1490),
    PremiumPlan(dropMb: 80, months: 6, cents: 2590),
    PremiumPlan(dropMb: 80, months: 12, cents: 4490),
    PremiumPlan(dropMb: 150, months: 3, cents: 1990),
    PremiumPlan(dropMb: 150, months: 6, cents: 3490),
    PremiumPlan(dropMb: 150, months: 12, cents: 5990),
    PremiumPlan(dropMb: 250, months: 3, cents: 2490),
    PremiumPlan(dropMb: 250, months: 6, cents: 4390),
    PremiumPlan(dropMb: 250, months: 12, cents: 7490),
  ];

  static PremiumPlan? byId(String id) {
    for (final p in plans) {
      if (p.id == id) return p;
    }
    return null;
  }

  static PremiumPlan plan(int dropMb, int months) =>
      plans.firstWhere((p) => p.dropMb == dropMb && p.months == months);

  /// Percent saved against buying 3-month plans of the same size.
  static int savingPercent(PremiumPlan p) {
    final base = plan(p.dropMb, 3);
    final full = base.cents * (p.months ~/ 3);
    return full == 0 ? 0 : ((full - p.cents) * 100 / full).round();
  }
}
