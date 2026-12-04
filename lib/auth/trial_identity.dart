import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'trial_source_stub.dart'
    if (dart.library.io) 'trial_source_io.dart'
    if (dart.library.js_interop) 'trial_source_web.dart' as platform;

/// How much a trial (anonymous) account may do. `firestore.rules` mirrors
/// [maxSends] (users/{uid}.dropsCreated and trials/{id}.uses).
class TrialLimits {
  const TrialLimits._();
  static const maxSends = 3;
}

/// Names this device for the trial limit, so starting a new trial account
/// (clearing the app's data, a private window) doesn't give 3 more sends.
///
/// The id is a SHA-256 of what the platform says about the device: the
/// machine id on Ubuntu, ANDROID_ID on Android, and on the web the browser's
/// traits (user agent, language, screen, time zone, cores), which is weaker
/// and can be shared by identical setups. Only the hash leaves the device,
/// as the document id `trials/{id}`. It is a speed bump, not a lock: the
/// rules can't verify what the client reports.
class TrialIdentity {
  TrialIdentity({Future<String?> Function()? source}) : _source = source ?? platform.deviceSource;

  final Future<String?> Function() _source;
  Future<String>? _id;

  static const _fallbackKey = 'trial.deviceId';

  /// 64 hex characters (`trials/{id}`).
  Future<String> id() => _id ??= _compute();

  Future<String> _compute() async {
    String? source;
    try {
      source = await _source();
    } catch (_) {}
    if (source == null || source.trim().isEmpty) source = await _fallback();
    return sha256.convert(utf8.encode('peteca-trial-v1|${source.trim()}')).toString();
  }

  /// A random id kept in preferences, where the platform gives nothing.
  static Future<String> _fallback() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_fallbackKey);
      if (existing != null) return existing;
      final random = Random.secure();
      final id = List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await prefs.setString(_fallbackKey, id);
      return id;
    } catch (_) {
      return 'unknown';
    }
  }
}
