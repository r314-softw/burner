import 'package:url_launcher/url_launcher.dart';

import 'plans_config.dart';

/// Who is buying, passed to the checkout so the payment can be matched to
/// the account (the owner then sets `users/{uid}.tier` to `clientPaid`).
class Buyer {
  const Buyer({required this.uid, required this.email});

  final String uid;
  final String email;
}

/// Starts a purchase of the paid plan.
///
/// Peteca has no backend, so it can't hold a gateway's secret API key or
/// receive payment webhooks. Gateways are therefore used through their
/// hosted checkout pages (payment links): the app opens the page for the
/// chosen [PriceOption], with the buyer's id and email attached so the
/// payment can be traced back to the account.
abstract class PaymentGateway {
  /// Short id used in `PETECA_PAYMENT_PROVIDER`.
  String get id;

  /// The URL the buyer is sent to.
  Uri checkoutUri(PriceOption option, Buyer buyer);

  /// Opens the checkout. False when there's no page to open.
  Future<bool> checkout(PriceOption option, Buyer buyer);
}

/// AbacatePay (PIX and cards, Brazil) through a payment link created in the
/// AbacatePay dashboard. Put each link in `PETECA_CHECKOUT_URL_MONTH` /
/// `_YEAR`. The account is attached as query parameters (`externalId`,
/// `email`); check in the AbacatePay dashboard how your link passes them on
/// to the payment, and switch to [HostedCheckoutGateway.queryKeys] if the
/// names differ.
class AbacatePayGateway extends HostedCheckoutGateway {
  AbacatePayGateway({super.launch})
      : super(queryKeys: const (uid: 'externalId', email: 'email'));

  @override
  String get id => 'abacatepay';
}

/// Any gateway with a hosted checkout page that accepts query parameters.
class HostedCheckoutGateway implements PaymentGateway {
  HostedCheckoutGateway({
    this.queryKeys = const (uid: 'client_reference_id', email: 'prefilled_email'),
    Future<bool> Function(Uri uri)? launch,
  }) : _launch = launch ?? _openExternally;

  /// Names of the query parameters that carry the buyer.
  final ({String uid, String email}) queryKeys;
  final Future<bool> Function(Uri uri) _launch;

  @override
  String get id => 'hosted';

  @override
  Uri checkoutUri(PriceOption option, Buyer buyer) {
    final base = Uri.parse(option.checkoutUrl);
    return base.replace(queryParameters: {
      ...base.queryParameters,
      queryKeys.uid: buyer.uid,
      queryKeys.email: buyer.email,
    });
  }

  @override
  Future<bool> checkout(PriceOption option, Buyer buyer) async {
    if (!option.purchasable) return false;
    return _launch(checkoutUri(option, buyer));
  }

  static Future<bool> _openExternally(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// The gateway named in [PlansConfig.paymentProvider].
PaymentGateway gatewayFor(PlansConfig config) => switch (config.paymentProvider) {
      'abacatepay' => AbacatePayGateway(),
      _ => HostedCheckoutGateway(),
    };
