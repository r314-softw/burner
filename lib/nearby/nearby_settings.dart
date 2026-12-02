import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local Nearby preferences (this device only).
///
/// - [stayVisible]: keep this device visible all the time (the beacon is
///   renewed before it expires, and a background service keeps it running on
///   Android), so people send to you without you opening the app.
/// - [everyone]: also broadcast over Bluetooth so people who are not signed in
///   to your account can find you. Off: only your own devices see you.
/// - [trustedEmails]: people whose requests are accepted automatically.
///   Your own account is always trusted.
class NearbySettings extends ChangeNotifier {
  NearbySettings({this._stayVisible = true, this._everyone = true});

  static const _stayKey = 'burner.nearby.stayVisible';
  static const _everyoneKey = 'burner.nearby.everyone';
  static const _trustedKey = 'burner.nearby.trusted';

  bool _stayVisible;
  bool _everyone;
  final _trusted = <String>{};

  bool get stayVisible => _stayVisible;
  bool get everyone => _everyone;
  Set<String> get trustedEmails => Set.unmodifiable(_trusted);

  bool isTrusted(String email) => _trusted.contains(_clean(email));

  static String _clean(String email) => email.trim().toLowerCase();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _stayVisible = prefs.getBool(_stayKey) ?? _stayVisible;
      _everyone = prefs.getBool(_everyoneKey) ?? _everyone;
      _trusted
        ..clear()
        ..addAll(prefs.getStringList(_trustedKey) ?? const []);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setStayVisible(bool value) =>
      _save(_stayKey, value, () => _stayVisible = value);

  Future<void> setEveryone(bool value) =>
      _save(_everyoneKey, value, () => _everyone = value);

  Future<void> trust(String email) async {
    if (!_trusted.add(_clean(email))) return;
    await _saveTrusted();
  }

  Future<void> untrust(String email) async {
    if (!_trusted.remove(_clean(email))) return;
    await _saveTrusted();
  }

  Future<void> _saveTrusted() async {
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_trustedKey, _trusted.toList()..sort());
    } catch (_) {}
  }

  Future<void> _save(String key, bool value, void Function() apply) async {
    apply();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }
}
