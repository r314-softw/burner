import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'nearby_service.dart';

/// The name other devices see in Nearby ("Ana's Pixel"), stored locally.
class DeviceIdentity extends ChangeNotifier {
  DeviceIdentity({String? platform}) : platform = platform ?? currentPlatform();

  static const _prefsKey = 'burner.nearby.deviceName';

  /// `android`, `linux` or `web` (written to the beacon document).
  final String platform;
  String _name = '';

  /// Localized default ("Celular Android"), set by the UI; English otherwise.
  String? localizedDefault;

  String get name => _name.isEmpty ? (localizedDefault ?? defaultName(platform)) : _name;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _name = prefs.getString(_prefsKey) ?? '';
      notifyListeners();
    } catch (_) {}
  }

  Future<void> rename(String value) async {
    _name = NearbyService.cleanDeviceName(value);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, _name);
    } catch (_) {}
  }

  static String currentPlatform() {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.linux => 'linux',
      TargetPlatform.windows => 'windows',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.iOS => 'ios',
      _ => 'device',
    };
  }

  static String defaultName(String platform) => switch (platform) {
        'android' => 'Android phone',
        'linux' => 'Ubuntu computer',
        'web' => 'Web browser',
        _ => 'Burner device',
      };
}
