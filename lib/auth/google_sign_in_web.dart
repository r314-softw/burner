import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';

import 'package:web/web.dart' as web;

import '../config/firebase_config.dart';
import 'google_sign_in.dart';

GoogleSignInSource? createGoogleSignIn(FirebaseConfig config, GoogleClients clients) =>
    clients.web.isEmpty ? null : WebGoogleSignIn(clients.web);

/// The website: Google's sign-in in a popup that lands on `google.html`
/// (same origin), which hands the ID token back over a BroadcastChannel.
///
/// Google's pages cut the popup's link to this window, so "the popup was
/// closed" can't be detected; a new attempt ends the previous one instead.
class WebGoogleSignIn implements GoogleSignInSource {
  WebGoogleSignIn(this.clientId, {this.timeout = const Duration(minutes: 3)});

  final String clientId;
  final Duration timeout;
  Completer<String?>? _pending;

  @override
  Future<String?> signIn() async {
    _pending?.complete(null);
    final done = _pending = Completer<String?>();
    final origin = web.window.location.origin;
    final state = _random(24);
    final nonce = _random(24);
    final url = Uri.parse('https://accounts.google.com/o/oauth2/v2/auth').replace(queryParameters: {
      'client_id': clientId,
      'redirect_uri': '$origin/google.html',
      'response_type': 'id_token',
      'scope': 'openid email profile',
      'state': state,
      'nonce': nonce,
      'prompt': 'select_account',
    });
    final channel = web.BroadcastChannel('peteca-google');
    channel.onmessage = (web.MessageEvent e) {
      final data = e.data.dartify();
      if (data is! Map || data['type'] != 'peteca-google' || data['state'] != state) return;
      final token = data['idToken'];
      final valid = token is String && _nonceOf(token) == nonce;
      if (!done.isCompleted) done.complete(valid ? token : null);
    }.toJS;
    try {
      final popup = web.window.open(url.toString(), 'peteca-google', 'popup,width=480,height=640');
      if (popup == null) throw StateError('popup blocked');
      return await done.future.timeout(timeout, onTimeout: () => null);
    } finally {
      channel.close();
      if (identical(_pending, done)) _pending = null;
    }
  }

  /// The `nonce` claim of an ID token (a JWT), to match it to this attempt.
  static String? _nonceOf(String jwt) {
    try {
      final payload = jwt.split('.')[1];
      final json = utf8.decode(base64Url.decode(base64Url.normalize(payload)));
      return (jsonDecode(json) as Map)['nonce'] as String?;
    } catch (_) {
      return null;
    }
  }

  static String _random(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    return String.fromCharCodes(List.generate(length, (_) => chars.codeUnitAt(r.nextInt(chars.length))));
  }
}
