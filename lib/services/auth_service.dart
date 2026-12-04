import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/bot_check.dart';
import '../config/firebase_config.dart';
import 'firebase_exception.dart';

/// How the user signed in.
enum AuthProvider {
  password,
  google,

  /// Trying Peteca without an account ([AuthService.startTrial]).
  anonymous,
}

/// The signed-in Firebase user.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    this.provider = AuthProvider.password,
  });

  final String uid;

  /// Empty for a trial (anonymous) user.
  final String email;

  final AuthProvider provider;

  /// Trying Peteca without an account ([AuthService.startTrial]).
  bool get isAnonymous => provider == AuthProvider.anonymous;
}

/// Firebase Authentication (email + password, Google, anonymous trial) over
/// the Identity Toolkit REST API, so the same code runs on Linux, web and
/// Android. Google's ID token comes from `lib/auth/google_sign_in.dart`.
///
/// The refresh token is persisted with shared_preferences; the short-lived ID
/// token is kept in memory and refreshed on demand by [idToken].
class AuthService extends ChangeNotifier {
  AuthService(this._config, {http.Client? client, BotCheck? botCheck})
      : _http = client ?? http.Client(),
        _botCheck = botCheck ?? BotCheck.none();

  static const _prefsKey = 'burner.auth.session';
  static const _identityBase = 'https://identitytoolkit.googleapis.com/v1';
  static const _tokenBase = 'https://securetoken.googleapis.com/v1';

  final FirebaseConfig _config;
  final http.Client _http;

  /// reCAPTCHA token for sign-in, sign-up and password reset.
  final BotCheck _botCheck;

  AuthUser? _user;
  String? _idToken;
  String? _refreshToken;
  DateTime _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);
  Future<String>? _refreshing;
  bool _restoring = true;

  AuthUser? get user => _user;
  bool get isSignedIn => _user != null;

  /// True until the persisted session (if any) has been restored.
  bool get isRestoring => _restoring;

  /// Restores a session saved by a previous run.
  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _refreshToken = data['refreshToken'] as String?;
      _user = AuthUser(
        uid: data['uid'] as String,
        email: data['email'] as String? ?? '',
        provider: data['anonymous'] == true
            ? AuthProvider.anonymous
            : AuthProvider.values.asNameMap()[data['provider']] ?? AuthProvider.password,
      );
      // Validate the refresh token now so a revoked session signs out early.
      await idToken();
    } on FirebaseRestException catch (e) {
      if (e.isAuthError) {
        await signOut();
      }
      // Network errors keep the cached session; the next call will retry.
    } catch (_) {
      await signOut();
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  Future<void> signIn(String email, String password) =>
      _passwordAuth('accounts:signInWithPassword', BotAction.signIn, email, password);

  /// Creates an account. During a trial this turns the trial account into
  /// a real one (same uid), so what was sent and the terms stay with it.
  Future<void> signUp(String email, String password) {
    if (_user?.isAnonymous ?? false) return _upgradeTrial(email, password);
    return _passwordAuth('accounts:signUp', BotAction.signUp, email, password);
  }

  bool get isTrial => _user?.isAnonymous ?? false;

  /// Signs in without an account (Firebase anonymous auth) to try Peteca.
  /// The rules limit what a trial account can do (see `firestore.rules`).
  Future<void> startTrial() async {
    final data = await _postJson(
      Uri.parse('$_identityBase/accounts:signUp?key=${_config.apiKey}'),
      {'returnSecureToken': true},
    );
    _setSession(data, email: '', provider: AuthProvider.anonymous);
    await _persist();
    notifyListeners();
  }

  /// Adds an email and password to the trial account.
  Future<void> _upgradeTrial(String email, String password) async {
    final data = await _postJson(
      Uri.parse('$_identityBase/accounts:update?key=${_config.apiKey}'),
      {
        'idToken': await idToken(),
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
    );
    _setSession(data, email: data['email'] as String? ?? email.trim());
    await _persist();
    notifyListeners();
  }

  /// Signs in with a Google ID token (from [GoogleSignInSource]).
  ///
  /// Firebase creates an account for a Google user it hasn't seen; unless
  /// [allowNew] (sign-up is open), that account is deleted again and
  /// `GOOGLE_NO_ACCOUNT` is thrown. During a trial the Google account is
  /// linked to the trial (same uid), like [signUp] does; if that Google
  /// account already has a Peteca account, it signs in to that one instead.
  Future<void> signInWithGoogle(String googleIdToken, {bool allowNew = false}) async {
    final trialToken = isTrial ? await idToken() : null;
    Map<String, dynamic> data;
    try {
      data = await _signInWithIdp(googleIdToken, linkTo: trialToken);
    } on FirebaseRestException catch (e) {
      if (trialToken == null || !e.code.startsWith('FEDERATED_USER_ID_ALREADY_LINKED')) rethrow;
      data = await _signInWithIdp(googleIdToken);
    }
    if (data['isNewUser'] == true && !allowNew && trialToken == null) {
      try {
        await _postJson(
          Uri.parse('$_identityBase/accounts:delete?key=${_config.apiKey}'),
          {'idToken': data['idToken']},
        );
      } catch (_) {}
      throw const FirebaseRestException('GOOGLE_NO_ACCOUNT', 'No Peteca account for this Google account.');
    }
    _setSession(data, email: data['email'] as String? ?? '', provider: AuthProvider.google);
    await _persist();
    notifyListeners();
  }

  /// Google's version of [reauthenticate]: a fresh sign-in, which must be
  /// the account that's signed in now.
  Future<void> reauthenticateWithGoogle(String googleIdToken) async {
    final uid = _user?.uid;
    if (uid == null) {
      throw const FirebaseRestException('NOT_SIGNED_IN', 'You are not signed in.');
    }
    final data = await _signInWithIdp(googleIdToken);
    if (data['localId'] != uid) {
      throw const FirebaseRestException('GOOGLE_OTHER_ACCOUNT', 'That is another Google account.');
    }
    _setSession(data, email: data['email'] as String? ?? _user!.email, provider: AuthProvider.google);
    await _persist();
  }

  Future<Map<String, dynamic>> _signInWithIdp(String googleIdToken, {String? linkTo}) =>
      _postJson(
        Uri.parse('$_identityBase/accounts:signInWithIdp?key=${_config.apiKey}'),
        {
          'postBody': 'id_token=${Uri.encodeQueryComponent(googleIdToken)}&providerId=google.com',
          'requestUri': 'http://localhost',
          'returnSecureToken': true,
          'returnIdpCredential': true,
          'idToken': ?linkTo,
        },
      );

  void _setSession(
    Map<String, dynamic> data, {
    required String email,
    AuthProvider provider = AuthProvider.password,
  }) {
    _user = AuthUser(
      uid: data['localId'] as String,
      email: email,
      provider: provider,
    );
    _idToken = data['idToken'] as String;
    _refreshToken = data['refreshToken'] as String;
    _expiresAt = DateTime.now()
        .add(Duration(seconds: int.parse(data['expiresIn'] as String)));
  }

  Future<void> sendPasswordReset(String email) async {
    await _postChecked(
      Uri.parse('$_identityBase/accounts:sendOobCode?key=${_config.apiKey}'),
      BotAction.passwordReset,
      {'requestType': 'PASSWORD_RESET', 'email': email.trim()},
    );
  }

  /// Signs in again with [password]: Firebase only deletes an account after a
  /// recent sign-in.
  Future<void> reauthenticate(String password) {
    final email = _user?.email;
    if (email == null) {
      throw const FirebaseRestException('NOT_SIGNED_IN', 'You are not signed in.');
    }
    return signIn(email, password);
  }

  /// Deletes the Firebase account itself, then signs out. Delete the user's
  /// data first (see AccountDeletion): afterwards the rules no longer let them.
  Future<void> deleteAccount() async {
    await _postJson(
      Uri.parse('$_identityBase/accounts:delete?key=${_config.apiKey}'),
      {'idToken': await idToken()},
    );
    await signOut();
  }

  Future<void> signOut() async {
    _user = null;
    _idToken = null;
    _refreshToken = null;
    _expiresAt = DateTime.fromMillisecondsSinceEpoch(0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    notifyListeners();
  }

  /// Returns a valid ID token, refreshing it when it is about to expire.
  Future<String> idToken() {
    final token = _idToken;
    if (token != null &&
        DateTime.now().isBefore(_expiresAt.subtract(const Duration(minutes: 1)))) {
      return Future.value(token);
    }
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<String> _refresh() async {
    final refreshToken = _refreshToken;
    if (refreshToken == null) {
      throw const FirebaseRestException('NOT_SIGNED_IN', 'You are not signed in.');
    }
    final response = await _http.post(
      Uri.parse('$_tokenBase/token?key=${_config.apiKey}'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'grant_type': 'refresh_token', 'refresh_token': refreshToken},
    );
    final data = FirebaseRestException.check(response);
    _idToken = data['id_token'] as String;
    _refreshToken = data['refresh_token'] as String;
    _expiresAt = DateTime.now()
        .add(Duration(seconds: int.parse(data['expires_in'] as String)));
    await _persist();
    return _idToken!;
  }

  Future<void> _passwordAuth(
    String endpoint,
    BotAction action,
    String email,
    String password,
  ) async {
    final data = await _postChecked(
      Uri.parse('$_identityBase/$endpoint?key=${_config.apiKey}'),
      action,
      {
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
    );
    _setSession(data, email: data['email'] as String? ?? email.trim());
    await _persist();
    notifyListeners();
  }

  /// Posts [body] with a reCAPTCHA token. If Firebase refuses the token (the
  /// check was just turned on, or the token was stale), tries once more with
  /// a fresh config and token.
  Future<Map<String, dynamic>> _postChecked(
    Uri uri,
    BotAction action,
    Map<String, Object?> body,
  ) async {
    try {
      return await _postJson(uri, {...body, ...await _botCheck.fields(action)});
    } on FirebaseRestException catch (e) {
      if (!e.code.contains('RECAPTCHA')) rethrow;
      _botCheck.forget();
      return _postJson(uri, {...body, ...await _botCheck.fields(action)});
    }
  }

  Future<Map<String, dynamic>> _postJson(Uri uri, Map<String, Object?> body) async {
    final response = await _http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return FirebaseRestException.check(response);
  }

  Future<void> _persist() async {
    final user = _user;
    if (user == null || _refreshToken == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'uid': user.uid,
        'email': user.email,
        'refreshToken': _refreshToken,
        if (user.isAnonymous) 'anonymous': true,
        if (user.provider == AuthProvider.google) 'provider': user.provider.name,
      }),
    );
  }
}
