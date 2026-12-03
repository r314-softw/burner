/// Plans and prices, set at build time from `config/plans.env.json`
/// (`--dart-define-from-file=config/plans.env.json`). Change the file and
/// rebuild: every platform gets the same prices. Nothing here is secret.
///
/// The limits themselves stay in `TierPolicy` (and `storage.rules`); this file
/// only says what the paid plan is called, what it costs and where to pay.
library;

enum BillingInterval { month, year }

/// One way to buy the paid plan (monthly or yearly).
class PriceOption {
  const PriceOption({
    required this.interval,
    required this.cents,
    required this.checkoutUrl,
  });

  final BillingInterval interval;

  /// Price in the smallest unit of [PlansConfig.currency] (1990 = 19.90).
  final int cents;

  /// Hosted checkout page of the payment gateway; empty = not on sale yet.
  final String checkoutUrl;

  double get amount => cents / 100;
  bool get purchasable => checkoutUrl.isNotEmpty;
}

class PlansConfig {
  const PlansConfig({
    required this.currency,
    required this.freeName,
    required this.paidName,
    required this.paidFeatures,
    required this.prices,
    required this.paymentProvider,
  });

  /// ISO 4217 code (`BRL`, `USD`).
  final String currency;
  final String freeName;
  final String paidName;
  final List<String> paidFeatures;

  /// Options with a price above zero, monthly first.
  final List<PriceOption> prices;

  /// Which [PaymentGateway] to use, e.g. `abacatepay`.
  final String paymentProvider;

  /// The paid plan has a price (it may still be "coming soon" without a
  /// checkout URL).
  bool get hasPaidPlan => prices.isNotEmpty;

  /// At least one option can actually be bought.
  bool get onSale => prices.any((p) => p.purchasable);

  static const _currency = String.fromEnvironment('PETECA_CURRENCY', defaultValue: 'BRL');
  static const _freeName = String.fromEnvironment('PETECA_PLAN_FREE_NAME', defaultValue: 'Free');
  static const _paidName = String.fromEnvironment('PETECA_PLAN_PAID_NAME', defaultValue: 'Peteca Pro');
  static const _features = String.fromEnvironment('PETECA_PLAN_PAID_FEATURES');
  static const _month = String.fromEnvironment('PETECA_PLAN_PAID_PRICE_MONTH_CENTS', defaultValue: '0');
  static const _year = String.fromEnvironment('PETECA_PLAN_PAID_PRICE_YEAR_CENTS', defaultValue: '0');
  static const _provider = String.fromEnvironment('PETECA_PAYMENT_PROVIDER', defaultValue: 'abacatepay');
  static const _urlMonth = String.fromEnvironment('PETECA_CHECKOUT_URL_MONTH');
  static const _urlYear = String.fromEnvironment('PETECA_CHECKOUT_URL_YEAR');

  /// The values this build was made with.
  static final PlansConfig fromEnvironment = parse({
    'PETECA_CURRENCY': _currency,
    'PETECA_PLAN_FREE_NAME': _freeName,
    'PETECA_PLAN_PAID_NAME': _paidName,
    'PETECA_PLAN_PAID_FEATURES': _features,
    'PETECA_PLAN_PAID_PRICE_MONTH_CENTS': _month,
    'PETECA_PLAN_PAID_PRICE_YEAR_CENTS': _year,
    'PETECA_PAYMENT_PROVIDER': _provider,
    'PETECA_CHECKOUT_URL_MONTH': _urlMonth,
    'PETECA_CHECKOUT_URL_YEAR': _urlYear,
  });

  /// Builds a config from the same keys as `config/plans.env.json`.
  static PlansConfig parse(Map<String, String> env) {
    int cents(String key) => int.tryParse((env[key] ?? '').trim()) ?? 0;
    final options = [
      (BillingInterval.month, 'PETECA_PLAN_PAID_PRICE_MONTH_CENTS', 'PETECA_CHECKOUT_URL_MONTH'),
      (BillingInterval.year, 'PETECA_PLAN_PAID_PRICE_YEAR_CENTS', 'PETECA_CHECKOUT_URL_YEAR'),
    ];
    return PlansConfig(
      currency: (env['PETECA_CURRENCY'] ?? 'BRL').trim().toUpperCase(),
      freeName: env['PETECA_PLAN_FREE_NAME'] ?? 'Free',
      paidName: env['PETECA_PLAN_PAID_NAME'] ?? 'Peteca Pro',
      paidFeatures: [
        for (final f in (env['PETECA_PLAN_PAID_FEATURES'] ?? '').split('|'))
          if (f.trim().isNotEmpty) f.trim(),
      ],
      prices: [
        for (final (interval, priceKey, urlKey) in options)
          if (cents(priceKey) > 0)
            PriceOption(
              interval: interval,
              cents: cents(priceKey),
              checkoutUrl: (env[urlKey] ?? '').trim(),
            ),
      ],
      paymentProvider: (env['PETECA_PAYMENT_PROVIDER'] ?? '').trim().toLowerCase(),
    );
  }
}
