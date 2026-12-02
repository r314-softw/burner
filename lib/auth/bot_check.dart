import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/firebase_config.dart';
import '../services/firebase_exception.dart';

/// The Identity Toolkit call a reCAPTCHA token is made for. The names are the
/// ones Firebase's own SDKs use.
enum BotAction {
  signIn('signInWithPassword'),
  signUp('signUpPassword'),
  passwordReset('getOobCode');

  const BotAction(this.name);
  final String name;
}

/// Which kind of reCAPTCHA key a [CaptchaSolver] produces tokens for.
enum BotClient {
  web('CLIENT_TYPE_WEB'),
  android('CLIENT_TYPE_ANDROID');

  const BotClient(this.value);
  final String value;
}

enum BotEnforcement { off, audit, enforce }

/// Produces a reCAPTCHA Enterprise token on this platform.
abstract class CaptchaSolver {
  BotClient get client;

  /// True when solving interrupts the user (the desktop opens the browser),
  /// so it's only done when Firebase actually enforces the check.
  bool get interactive;

  Future<String> solve(String siteKey, BotAction action);
}

/// Firebase Auth bot protection (reCAPTCHA Enterprise for email/password).
///
/// Asks Identity Toolkit whether the check is on (`v2/recaptchaConfig`, which
/// also hands out the site key), gets a token from the platform's
/// [CaptchaSolver] and returns the fields to add to the auth request.
/// Firebase verifies the token itself, so no backend is involved.
///
/// It fails open: if the check is off, or the config can't be read, the
/// request goes without a token and Firebase decides.
class BotCheck {
  BotCheck(this._config, {this.solver, http.Client? client})
      : _http = client ?? http.Client();

  /// No check at all (tests, unsupported platforms).
  BotCheck.none()
      : _config = const FirebaseConfig(apiKey: '', projectId: '', storageBucket: ''),
        solver = null,
        _http = null;

  static const _configTtl = Duration(minutes: 15);

  final FirebaseConfig _config;
  /// Null where there's no way to get a token: requests go without one.
  final CaptchaSolver? solver;
  final http.Client? _http;

  _BotConfig? _cached;
  DateTime _fetchedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Drops the cached config, e.g. after Firebase refused a request.
  void forget() => _cached = null;

  /// Extra body fields for [action]. Password reset names the token
  /// `captchaResp`, the others `captchaResponse`.
  Future<Map<String, Object?>> fields(BotAction action) async {
    final solver = this.solver;
    if (solver == null) return const {};
    final config = await _load(solver.client);
    if (config == null ||
        config.enforcement == BotEnforcement.off ||
        config.siteKey.isEmpty) {
      return const {};
    }
    if (config.enforcement == BotEnforcement.audit && solver.interactive) {
      return const {};
    }
    final String token;
    try {
      token = await solver.solve(config.siteKey, action);
    } on Object {
      if (config.enforcement == BotEnforcement.enforce) {
        throw const FirebaseRestException('RECAPTCHA_FAILED', 'Bot check failed.');
      }
      return const {};
    }
    return {
      action == BotAction.passwordReset ? 'captchaResp' : 'captchaResponse': token,
      'clientType': solver.client.value,
      'recaptchaVersion': 'RECAPTCHA_ENTERPRISE',
    };
  }

  Future<_BotConfig?> _load(BotClient client) async {
    final cached = _cached;
    if (cached != null && DateTime.now().difference(_fetchedAt) < _configTtl) {
      return cached;
    }
    try {
      final response = await _http!.get(Uri.parse(
        'https://identitytoolkit.googleapis.com/v2/recaptchaConfig'
        '?key=${_config.apiKey}&clientType=${client.value}'
        '&version=RECAPTCHA_ENTERPRISE',
      ));
      if (response.statusCode != 200) return null;
      _cached = _BotConfig.parse(jsonDecode(response.body));
      _fetchedAt = DateTime.now();
      return _cached;
    } on Object {
      return null;
    }
  }
}

class _BotConfig {
  const _BotConfig(this.siteKey, this.enforcement);

  final String siteKey;
  final BotEnforcement enforcement;

  /// `recaptchaKey` is `projects/{project}/keys/{siteKey}`.
  static _BotConfig parse(Object? json) {
    final map = json is Map ? json : const {};
    final key = '${map['recaptchaKey'] ?? ''}';
    final slash = key.lastIndexOf('/keys/');
    var enforcement = BotEnforcement.off;
    for (final s in map['recaptchaEnforcementState'] as List? ?? const []) {
      if (s is Map && s['provider'] == 'EMAIL_PASSWORD_PROVIDER') {
        enforcement = switch (s['enforcementState']) {
          'AUDIT' => BotEnforcement.audit,
          'ENFORCE' => BotEnforcement.enforce,
          _ => BotEnforcement.off,
        };
      }
    }
    return _BotConfig(slash < 0 ? '' : key.substring(slash + 6), enforcement);
  }
}
