import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'release_info.dart';
import 'update_checker.dart';
import 'update_installer.dart';
import '../telemetry/telemetry.dart';

enum UpdateStage { idle, available, downloading, ready, installing, failed }

/// Checks for new releases, downloads them in the background and installs on
/// request. Ubuntu and Windows only; everywhere else it stays idle.
///
/// Flow: check at start and every [every] → newer release found → (when
/// automatic) download and verify its SHA-256 → "ready" → the user taps
/// **Update and restart** and the installer runs.
class UpdateController extends ChangeNotifier {
  UpdateController({
    required this._checker,
    required this._installer,
    this.every = const Duration(hours: 6),
  });

  static const _autoKey = 'burner.updates.auto';

  final UpdateChecker _checker;
  final UpdateInstaller _installer;
  final Duration every;

  UpdateStage _stage = UpdateStage.idle;
  ReleaseInfo? _release;
  String? _path;
  double _progress = 0;
  Object? _error;
  bool _auto = true;
  String? _dismissed;
  Timer? _timer;
  bool _busy = false;

  UpdateStage get stage => _stage;
  ReleaseInfo? get release => _release;
  double get progress => _progress;
  Object? get error => _error;
  bool get automatic => _auto;

  /// Whether this platform can update itself at all.
  bool get supported => _installer.platform != null;

  /// A banner should be visible.
  bool get showBanner =>
      _stage != UpdateStage.idle && _release != null && _release!.version != _dismissed;

  Future<void> start() async {
    if (!supported) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _auto = prefs.getBool(_autoKey) ?? true;
    } catch (_) {}
    notifyListeners();
    if (_auto) {
      await checkNow();
      _timer = Timer.periodic(every, (_) => checkNow());
    }
  }

  Future<void> setAutomatic(bool value) async {
    _auto = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_autoKey, value);
    } catch (_) {}
    _timer?.cancel();
    _timer = null;
    if (value && supported) {
      _timer = Timer.periodic(every, (_) => checkNow());
      await checkNow();
    }
  }

  /// Looks for a newer release now (also used by "Check for updates").
  Future<void> checkNow() async {
    if (!supported || _busy) return;
    if (_stage == UpdateStage.downloading ||
        _stage == UpdateStage.installing ||
        _stage == UpdateStage.ready) {
      return;
    }
    _busy = true;
    try {
      final found = await _checker.check();
      if (found == null) return;
      _release = found;
      _error = null;
      _set(UpdateStage.available);
      if (_auto) await download();
    } finally {
      _busy = false;
    }
  }

  /// Downloads the release and checks it against the published SHA-256.
  Future<void> download() async {
    final release = _release;
    if (release == null) return;
    _progress = 0;
    _set(UpdateStage.downloading);
    try {
      final expected = await _checker.expectedChecksum(release);
      final path = await _installer.download(
        release.assetUrl,
        release.assetName,
        onProgress: (p) {
          _progress = p;
          notifyListeners();
        },
      );
      if (expected == null) throw StateError('No checksum published for ${release.assetName}');
      final actual = await _installer.sha256Of(path);
      if (actual != expected) throw StateError('Checksum mismatch for ${release.assetName}');
      _path = path;
      _set(UpdateStage.ready);
    } catch (e) {
      _error = e;
      _set(UpdateStage.failed);
    }
  }

  /// Installs the downloaded update and restarts Peteca.
  Future<void> installNow() async {
    if (_stage == UpdateStage.available || _stage == UpdateStage.failed) {
      await download();
    }
    final path = _path;
    if (_stage != UpdateStage.ready || path == null) return;
    _set(UpdateStage.installing);
    Telemetry.instance.event('update_install', {'to_version': _release?.version});
    try {
      await _installer.install(path);
    } catch (e) {
      _error = e;
      _set(UpdateStage.failed);
    }
  }

  /// Hides the banner for this version.
  void dismiss() {
    _dismissed = _release?.version;
    notifyListeners();
  }

  void _set(UpdateStage s) {
    _stage = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
