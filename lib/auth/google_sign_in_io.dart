import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../config/firebase_config.dart';
import 'google_sign_in.dart';

GoogleSignInSource? createGoogleSignIn(FirebaseConfig config, GoogleClients clients) {
  if (Platform.isAndroid) {
    return clients.web.isEmpty ? null : AndroidGoogleSignIn(clients.web);
  }
  if (Platform.isLinux || Platform.isWindows) {
    if (clients.desktop.isEmpty) return null;
    final base = config.webUrl.isNotEmpty
        ? config.webUrl
        : 'https://${config.projectId}.web.app';
    return DesktopGoogleSignIn(
      clientId: clients.desktop,
      clientSecret: clients.desktopSecret,
      donePage: Uri.parse(base).resolve('google.html'),
    );
  }
  return null;
}

/// The Android account picker (Credential Manager, via google_sign_in).
class AndroidGoogleSignIn implements GoogleSignInSource {
  AndroidGoogleSignIn(this.serverClientId);

  final String serverClientId;
  Future<void>? _init;

  @override
  Future<String?> signIn() async {
    final google = GoogleSignIn.instance;
    await (_init ??= google.initialize(serverClientId: serverClientId));
    try {
      final account = await google.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
  }
}

/// Ubuntu/Windows: Google's sign-in page opens in the user's browser and
/// returns to a one-off loopback server here (OAuth for installed apps,
/// with PKCE), then the code is exchanged for an ID token.
class DesktopGoogleSignIn implements GoogleSignInSource {
  DesktopGoogleSignIn({
    required this.clientId,
    required this.clientSecret,
    required this.donePage,
    http.Client? client,
    this.launch = _launch,
    this.timeout = const Duration(minutes: 5),
  }) : _http = client ?? http.Client();

  final String clientId;
  final String clientSecret;

  /// Where the browser lands afterwards ("You can go back to Peteca").
  final Uri donePage;
  final http.Client _http;
  final Future<bool> Function(Uri url) launch;
  final Duration timeout;

  static Future<bool> _launch(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

  static const authEndpoint = 'https://accounts.google.com/o/oauth2/v2/auth';
  static const tokenEndpoint = 'https://oauth2.googleapis.com/token';

  @override
  Future<String?> signIn() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final redirect = 'http://127.0.0.1:${server.port}';
    final verifier = randomString(64);
    final state = randomString(24);
    final code = Completer<String?>();
    server.listen((request) async {
      final q = request.uri.queryParameters;
      if (q['state'] == state && (q.containsKey('code') || q.containsKey('error'))) {
        request.response
          ..statusCode = HttpStatus.found
          ..headers.set(HttpHeaders.locationHeader,
              donePage.replace(queryParameters: {'done': q.containsKey('code') ? '1' : '0'}).toString());
        if (!code.isCompleted) code.complete(q['code']); // null: refused or closed
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });
    try {
      final url = authUrl(redirect: redirect, state: state, verifier: verifier);
      if (!await launch(url)) throw StateError('no browser');
      final got = await code.future.timeout(timeout, onTimeout: () => null);
      if (got == null) return null;
      return await exchange(got, redirect: redirect, verifier: verifier);
    } finally {
      await server.close(force: true);
    }
  }

  Uri authUrl({required String redirect, required String state, required String verifier}) =>
      Uri.parse(authEndpoint).replace(queryParameters: {
        'client_id': clientId,
        'redirect_uri': redirect,
        'response_type': 'code',
        'scope': 'openid email profile',
        'state': state,
        'code_challenge': challenge(verifier),
        'code_challenge_method': 'S256',
        'prompt': 'select_account',
      });

  /// Trades the authorization [code] for Google's ID token.
  Future<String> exchange(String code, {required String redirect, required String verifier}) async {
    final response = await _http.post(Uri.parse(tokenEndpoint), body: {
      'code': code,
      'client_id': clientId,
      'client_secret': clientSecret,
      'redirect_uri': redirect,
      'grant_type': 'authorization_code',
      'code_verifier': verifier,
    });
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final token = data['id_token'];
    if (response.statusCode != 200 || token is! String) {
      throw StateError('Google token exchange failed: ${data['error'] ?? response.statusCode}');
    }
    return token;
  }

  /// PKCE S256: base64url(sha256(verifier)) without padding.
  static String challenge(String verifier) =>
      base64Url.encode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', '');

  static String randomString(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final r = Random.secure();
    return String.fromCharCodes(List.generate(length, (_) => chars.codeUnitAt(r.nextInt(chars.length))));
  }
}
