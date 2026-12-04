import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/firebase_config.dart';
import '../services/firestore_client.dart';
import 'plans_config.dart';

/// An error from the payment functions; [code] is their `error` field
/// (`testers_only`, `smaller_than_active`, `sign_up_required`,
/// `payments_not_configured`, `purchase_not_found`…) or `network`.
class BillingException implements Exception {
  const BillingException(this.code, [this.status]);
  final String code;
  final int? status;

  @override
  String toString() => 'BillingException($code${status == null ? '' : ', $status'})';
}

/// Calls the Premium payment functions (functions/billing.js) with the
/// signed-in user's ID token.
class BillingApi {
  BillingApi(
    this._config,
    this._token, {
    required this.plans,
    http.Client? client,
  }) : _http = client ?? http.Client();

  final FirebaseConfig _config;
  final TokenProvider _token;
  final PlansConfig plans;
  final http.Client _http;

  Uri url(String function) => Uri.https(
        '${plans.functionsRegion}-${_config.projectId}.cloudfunctions.net',
        '/$function',
      );

  Future<Map<String, dynamic>> _post(String function, Map<String, Object?> body) async {
    final http.Response res;
    try {
      res = await _http.post(
        url(function),
        headers: {
          'Authorization': 'Bearer ${await _token()}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );
    } catch (_) {
      throw const BillingException('network');
    }
    Map<String, dynamic> json = const {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) json = decoded;
    } catch (_) {}
    if (res.statusCode != 200) {
      throw BillingException(json['error'] as String? ?? 'http_${res.statusCode}', res.statusCode);
    }
    return json;
  }

  /// Creates an AbacatePay checkout for [planId] in this build's payment
  /// environment. Returns the order to watch and the page to open.
  Future<({String orderId, Uri url})> createCheckout(String planId) async {
    final json = await _post('createCheckout', {'planId': planId, 'env': plans.env.name});
    final orderId = json['orderId'];
    final url = Uri.tryParse(json['url'] as String? ?? '');
    if (orderId is! String || url == null || !url.hasScheme) {
      throw const BillingException('bad_response');
    }
    return (orderId: orderId, url: url);
  }

  /// Has a Google Play purchase checked and the plan switched on. Returns
  /// the order id.
  Future<String> verifyPlayPurchase(String productId, String purchaseToken) async {
    final json = await _post('verifyPlayPurchase', {
      'productId': productId,
      'purchaseToken': purchaseToken,
    });
    final orderId = json['orderId'];
    if (orderId is! String) throw const BillingException('bad_response');
    return orderId;
  }
}
