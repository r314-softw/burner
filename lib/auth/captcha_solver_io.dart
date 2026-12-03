import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/firebase_config.dart';
import 'bot_check.dart';

CaptchaSolver? createCaptchaSolver(FirebaseConfig config) {
  if (Platform.isAndroid) return AndroidCaptchaSolver();
  if (Platform.isLinux || Platform.isWindows) {
    final base = config.webUrl.isNotEmpty
        ? config.webUrl
        : 'https://${config.projectId}.web.app';
    return BrowserCaptchaSolver(Uri.parse(base).resolve('captcha.html'));
  }
  return null;
}

/// The reCAPTCHA Enterprise Android SDK, in `RecaptchaChannel.kt`.
class AndroidCaptchaSolver implements CaptchaSolver {
  AndroidCaptchaSolver({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('burner/recaptcha');

  final MethodChannel _channel;

  @override
  BotClient get client => BotClient.android;

  @override
  bool get interactive => false;

  @override
  Future<String> solve(String siteKey, BotAction action) async {
    final token = await _channel
        .invokeMethod<String>('execute', {'siteKey': siteKey, 'action': action.name})
        .timeout(const Duration(seconds: 30));
    if (token == null || token.isEmpty) throw StateError('no token');
    return token;
  }
}

/// Ubuntu/Windows have no reCAPTCHA SDK and no web view, so the check runs
/// in the user's browser: `web/captcha.html` on Hosting (a domain the web key
/// allows) gets a token and redirects to a one-off loopback server here,
/// like an OAuth desktop sign-in.
class BrowserCaptchaSolver implements CaptchaSolver {
  BrowserCaptchaSolver(this.page, {this.timeout = const Duration(minutes: 3)});

  final Uri page;
  final Duration timeout;

  @override
  BotClient get client => BotClient.web;

  @override
  bool get interactive => true;

  @override
  Future<String> solve(String siteKey, BotAction action) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final nonce = _nonce();
    final token = Completer<String>();
    server.listen((request) async {
      final q = request.uri.queryParameters;
      final t = q['t'] ?? '';
      if (request.uri.path == '/done' && q['n'] == nonce && t.isNotEmpty) {
        request.response
          ..statusCode = HttpStatus.found
          ..headers.set(HttpHeaders.locationHeader,
              page.replace(queryParameters: {'done': '1'}).toString());
        if (!token.isCompleted) token.complete(t);
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });
    try {
      final url = page.replace(queryParameters: {
        'k': siteKey,
        'a': action.name,
        'p': '${server.port}',
        'n': nonce,
      });
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw StateError('no browser');
      }
      return await token.future.timeout(timeout);
    } finally {
      await server.close(force: true);
    }
  }

  static String _nonce() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}
