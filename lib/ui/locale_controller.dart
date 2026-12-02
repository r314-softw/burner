import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';

/// The app language: follows the system unless the user picked one
/// (English, Español, Português). Remembered across launches.
class LocaleController extends ChangeNotifier {
  static const _prefsKey = 'burner.locale';

  /// Languages offered in the picker, with their own names.
  static const choices = {'en': 'English', 'es': 'Español', 'pt': 'Português'};

  Locale? _locale;

  /// Null means "system default".
  Locale? get locale => _locale;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_prefsKey);
      _locale = code != null && choices.containsKey(code) ? Locale(code) : null;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> set(Locale? locale) async {
    _locale = locale;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (locale == null) {
        await prefs.remove(_prefsKey);
      } else {
        await prefs.setString(_prefsKey, locale.languageCode);
      }
    } catch (_) {}
  }

  /// Picks the supported locale for the device's languages (pt-BR → pt).
  static Locale resolve(List<Locale>? device, Iterable<Locale> supported) {
    for (final l in device ?? const <Locale>[]) {
      for (final s in supported) {
        if (s.languageCode == l.languageCode) return s;
      }
    }
    return const Locale('en');
  }
}

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
