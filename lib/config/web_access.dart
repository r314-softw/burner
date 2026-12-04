import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Closed beta on the deployed website: while `PETECA_WEB_ACCESS_KEY` is set,
/// the web app on the internet shows a "closed beta" page unless the visitor
/// opened it once with `?access=<key>` (remembered in that browser).
///
/// Not applied to local web builds (localhost) or the desktop and Android
/// apps. Public share links (`?p=`) still open, since whoever got one was
/// sent it by a tester. The key ships inside the web app's JavaScript, so this
/// keeps the general public out; it isn't a security boundary (the rules
/// are).
class WebAccess {
  const WebAccess._();

  static const accessKey = String.fromEnvironment('PETECA_WEB_ACCESS_KEY');
  static const param = 'access';
  static const _prefsKey = 'web.access';

  static bool isLocalHost(String host) =>
      host == 'localhost' ||
      host == '127.0.0.1' ||
      host == '::1' ||
      host == '[::1]' ||
      host.endsWith('.localhost');

  /// The gate is on for this page.
  static bool applies(Uri page, {bool isWeb = kIsWeb, String key = accessKey}) =>
      isWeb && key.isNotEmpty && !isLocalHost(page.host);

  /// Whether this visit may use the app.
  static Future<bool> allowed(
    Uri page, {
    bool isWeb = kIsWeb,
    String key = accessKey,
  }) async {
    if (!applies(page, isWeb: isWeb, key: key)) return true;
    if (page.queryParameters.containsKey('p')) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (page.queryParameters[param] == key) {
        await prefs.setString(_prefsKey, key);
        return true;
      }
      return prefs.getString(_prefsKey) == key;
    } catch (_) {
      return page.queryParameters[param] == key;
    }
  }
}
