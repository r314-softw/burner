import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/firestore_client.dart';
import 'billing_api.dart';
import 'plans_config.dart';
import 'premium_catalog.dart';

/// Where Premium is bought. Every store ends the same way: an `orders/{id}`
/// document that the payment functions mark `paid` once the plan is on.
abstract class PremiumStore {
  /// Google Play (true) or AbacatePay's web checkout (false).
  bool get usesPlay;

  /// Prices as the store shows them, by plan id (Google Play localizes
  /// them). Empty means "use the catalog price".
  Future<Map<String, String>> localizedPrices() async => const {};

  /// Starts buying [plan] and returns the order to watch. Throws
  /// [BillingException] (`cancelled` when the user backed out).
  Future<String> buy(PremiumPlan plan);

  void dispose() {}
}

/// AbacatePay hosted checkout (PIX and card), opened in the browser. Used on
/// the web, Ubuntu, Windows and sideloaded Android builds.
class AbacatePayStore extends PremiumStore {
  AbacatePayStore(this.api, {Future<bool> Function(Uri url)? launch})
      : _launch = launch ?? _open;

  final BillingApi api;
  final Future<bool> Function(Uri url) _launch;

  @override
  bool get usesPlay => false;

  @override
  Future<String> buy(PremiumPlan plan) async {
    final checkout = await api.createCheckout(plan.id);
    if (!await _launch(checkout.url)) throw const BillingException('open_failed');
    return checkout.orderId;
  }

  static Future<bool> _open(Uri url) => launchUrl(
        url,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
}

/// Google Play Billing (Android builds from the Play Store). The plans are
/// consumable in-app products with the catalog ids; each purchase is checked
/// by `verifyPlayPurchase` before it is consumed.
class PlayStore extends PremiumStore {
  PlayStore(this.api, {required this.uid, InAppPurchase? iap})
      : _iap = iap ?? InAppPurchase.instance;

  final BillingApi api;

  /// The signed-in user's uid, sent hashed with the purchase so the server
  /// can refuse a token bought by another account.
  final String? Function() uid;
  final InAppPurchase _iap;

  StreamSubscription<List<PurchaseDetails>>? _sub;
  final _waiting = <String, Completer<String>>{};
  Map<String, ProductDetails>? _products;

  @override
  bool get usesPlay => true;

  /// Hex SHA-256 of [uid]; matches `accountHash` in functions/billing.js.
  static String accountHash(String uid) => sha256.convert(utf8.encode(uid)).toString();

  /// Listens for purchases, including ones left unfinished by an earlier
  /// run (the app was killed before they were verified).
  void start() {
    _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (Object _) {});
  }

  Future<Map<String, ProductDetails>> _load() async {
    if (_products != null) return _products!;
    if (!await _iap.isAvailable()) throw const BillingException('store_unavailable');
    final res = await _iap.queryProductDetails({for (final p in PremiumCatalog.plans) p.id});
    return _products = {for (final d in res.productDetails) d.id: d};
  }

  @override
  Future<Map<String, String>> localizedPrices() async {
    try {
      return {for (final e in (await _load()).entries) e.key: e.value.price};
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<String> buy(PremiumPlan plan) async {
    start();
    final user = uid();
    if (user == null) throw const BillingException('unauthenticated');
    final details = (await _load())[plan.id];
    if (details == null) throw const BillingException('store_unavailable');
    final done = _waiting[plan.id] = Completer<String>();
    final launched = await _iap.buyConsumable(
      purchaseParam: PurchaseParam(
        productDetails: details,
        applicationUserName: accountHash(user),
      ),
    );
    if (!launched) {
      _waiting.remove(plan.id);
      throw const BillingException('store_unavailable');
    }
    return done.future;
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      final waiter = _waiting[p.productID];
      switch (p.status) {
        case PurchaseStatus.pending:
          // Slow payment method: Play reports it again once it settles.
          break;
        case PurchaseStatus.canceled:
          _waiting.remove(p.productID)?.completeError(const BillingException('cancelled'));
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        case PurchaseStatus.error:
          _waiting.remove(p.productID)?.completeError(const BillingException('store_error'));
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          try {
            final orderId = await api.verifyPlayPurchase(
              p.productID,
              p.verificationData.serverVerificationData,
            );
            // Consumes it (buyConsumable's autoConsume), so it can be bought
            // again to extend the plan.
            if (p.pendingCompletePurchase) await _iap.completePurchase(p);
            _waiting.remove(p.productID)?.complete(orderId);
          } catch (e) {
            // Not consumed: Play delivers it again on the next start and
            // the check is retried (it is idempotent per purchase token).
            debugPrint('Play purchase not verified yet: $e');
            if (waiter != null && !waiter.isCompleted) {
              _waiting.remove(p.productID);
              waiter.completeError(e is BillingException ? e : const BillingException('verify_failed'));
            }
          }
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _sub = null;
  }
}

/// The store for this platform and build ([PlansConfig.androidBilling]).
PremiumStore createPremiumStore(
  BillingApi api, {
  required String? Function() uid,
}) {
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  if (android && api.plans.androidBilling == AndroidBilling.play) {
    return PlayStore(api, uid: uid)..start();
  }
  return AbacatePayStore(api);
}

/// Reads `orders/{id}` to learn whether a purchase went through.
class OrderStatusReader {
  OrderStatusReader(this._firestore);
  final FirestoreClient _firestore;

  /// `pending`, `paid`, `refunded`… or null when it can't be read yet.
  Future<String?> status(String orderId) async {
    try {
      final doc = await _firestore.get('orders/$orderId');
      return doc?.data['status'] as String?;
    } catch (_) {
      return null;
    }
  }
}
