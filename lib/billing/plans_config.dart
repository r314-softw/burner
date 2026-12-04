/// Build-time payment settings from `config/plans.env.json`
/// (`--dart-define-from-file=config/plans.env.json`). Nothing here is secret:
/// the AbacatePay keys live in the payment functions' Secret Manager.
///
/// What can be bought and for how much is [PremiumCatalog]; this file only
/// says which payment environment and which Android store a build uses.
library;

/// Which AbacatePay key the functions charge with. `sandbox` builds can
/// only be paid by testers (billing/settings.sandboxTesters or dev tier),
/// with AbacatePay's test cards and simulated PIX.
enum PaymentEnv {
  sandbox,
  production;

  static PaymentEnv parse(String? value) =>
      value?.trim().toLowerCase() == 'production' ? production : sandbox;
}

/// How Android builds take payments: Google Play Billing (required for
/// Play Store builds) or the AbacatePay web checkout (sideloaded builds,
/// e.g. ApkDrop, where Play isn't involved).
enum AndroidBilling {
  play,
  abacatepay;

  static AndroidBilling parse(String? value) =>
      value?.trim().toLowerCase() == 'abacatepay' ? abacatepay : play;
}

class PlansConfig {
  const PlansConfig({
    this.currency = 'BRL',
    this.env = PaymentEnv.sandbox,
    this.androidBilling = AndroidBilling.play,
    this.functionsRegion = 'southamerica-east1',
  });

  /// ISO 4217 code of the catalog prices.
  final String currency;
  final PaymentEnv env;
  final AndroidBilling androidBilling;

  /// Region of the payment functions (functions/billing.js).
  final String functionsRegion;

  static const _currency = String.fromEnvironment('PETECA_CURRENCY', defaultValue: 'BRL');
  static const _env = String.fromEnvironment('PETECA_PAYMENT_ENV', defaultValue: 'sandbox');
  static const _android = String.fromEnvironment('PETECA_ANDROID_BILLING', defaultValue: 'play');
  static const _region = String.fromEnvironment(
    'PETECA_FUNCTIONS_REGION',
    defaultValue: 'southamerica-east1',
  );

  /// The values this build was made with.
  static final PlansConfig fromEnvironment = parse({
    'PETECA_CURRENCY': _currency,
    'PETECA_PAYMENT_ENV': _env,
    'PETECA_ANDROID_BILLING': _android,
    'PETECA_FUNCTIONS_REGION': _region,
  });

  /// Builds a config from the same keys as `config/plans.env.json`.
  static PlansConfig parse(Map<String, String> env) => PlansConfig(
        currency: (env['PETECA_CURRENCY'] ?? 'BRL').trim().toUpperCase(),
        env: PaymentEnv.parse(env['PETECA_PAYMENT_ENV']),
        androidBilling: AndroidBilling.parse(env['PETECA_ANDROID_BILLING']),
        functionsRegion: (env['PETECA_FUNCTIONS_REGION'] ?? '').trim().isEmpty
            ? 'southamerica-east1'
            : env['PETECA_FUNCTIONS_REGION']!.trim(),
      );
}
