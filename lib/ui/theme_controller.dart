import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light or dark: follows the system unless the user picked one.
/// Remembered on this device across launches.
class ThemeController extends ChangeNotifier {
  static const _prefsKey = 'burner.theme';

  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(_prefsKey);
      _mode = ThemeMode.values.firstWhere(
        (m) => m != ThemeMode.system && m.name == name,
        orElse: () => ThemeMode.system,
      );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> set(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mode == ThemeMode.system) {
        await prefs.remove(_prefsKey);
      } else {
        await prefs.setString(_prefsKey, mode.name);
      }
    } catch (_) {}
  }
}
