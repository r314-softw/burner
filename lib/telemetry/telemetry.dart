import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics_client.dart';
import 'error_reporter.dart';

/// Product analytics, conversions, performance timings and crash reports.
///
/// One process-wide [instance], like a logger, so services can record events
/// without every constructor taking another dependency. It is a no-op until
/// `main.dart` installs a configured one, so tests send nothing.
///
/// Privacy: events carry an anonymous random install id, never the account's
/// uid, email, drop codes, file names or text. The user can turn it all off
/// (account menu), which is remembered on this device.
class Telemetry extends ChangeNotifier {
  Telemetry({
    this.analytics,
    this.errors,
    this.platform = '',
    this.version = '',
    this.ignore = _never,
  });

  /// Sends nothing.
  Telemetry.disabled() : this();

  static Telemetry instance = Telemetry.disabled();

  final AnalyticsClient? analytics;
  final ErrorReporter? errors;
  final String platform;
  final String version;

  /// Errors that aren't bugs (no network, for one) and aren't reported.
  final bool Function(Object error) ignore;

  static bool _never(Object _) => false;

  static const _enabledKey = 'telemetry.enabled';
  static const _clientIdKey = 'telemetry.clientId';

  bool _enabled = true;
  bool _undecided = false;
  bool _bound = false;

  /// Whether this device shares usage and crash reports (on by default in
  /// the apps; on the web only once the visitor accepts, see [undecided]).
  bool get enabled => _enabled;

  /// The web's cookie choice hasn't been made yet: nothing is sent and no
  /// analytics id is stored until [setEnabled] records it.
  bool get undecided => _undecided;

  /// Whether there is anything to switch off (a configured build).
  bool get available => analytics != null || errors != null;

  /// Reads the saved choice. With [askFirst] (the web, where analytics
  /// storage needs consent) it starts off and [undecided] until the
  /// visitor picks; the apps start on and can be switched off.
  Future<void> load({bool askFirst = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_enabledKey);
    _enabled = saved ?? !askFirst;
    _undecided = saved == null && askFirst && available;
    if (_enabled) await _bind(prefs);
    analytics?.setUserProperty('platform', platform);
    analytics?.setUserProperty('app_version', version);
    if (!_enabled) analytics?.discard();
    notifyListeners();
  }

  /// The analytics client id, created on first use (only once sharing is on).
  Future<void> _bind(SharedPreferences prefs) async {
    if (_bound) return;
    var id = prefs.getString(_clientIdKey);
    if (id == null) {
      final r = Random.secure();
      // GA4's own format: random number + first-seen time.
      id = '${r.nextInt(1 << 31)}.${DateTime.now().millisecondsSinceEpoch ~/ 1000}';
      await prefs.setString(_clientIdKey, id);
    }
    analytics?.bind(id);
    _bound = true;
  }

  Future<void> setEnabled(bool value) async {
    if (value == _enabled && !_undecided) return;
    final wasUndecided = _undecided;
    _undecided = false;
    if (value != _enabled) {
      if (!value) event('telemetry_off');
      await analytics?.flush();
      _enabled = value;
      if (!value) analytics?.discard();
    }
    final prefs = await SharedPreferences.getInstance();
    if (value) {
      await _bind(prefs);
    } else {
      // Switched off: forget the analytics id too (a new one if it's
      // switched back on).
      await prefs.remove(_clientIdKey);
      _bound = false;
    }
    notifyListeners();
    await prefs.setBool(_enabledKey, value);
    if (wasUndecided) event('cookie_choice', {'analytics': value});
  }

  /// Records an analytics event. Names and parameters follow GA4's rules:
  /// letters, digits and `_`, up to 40 characters.
  void event(String name, [Map<String, Object?> params = const {}]) {
    final a = analytics;
    if (!_enabled || a == null) return;
    a.log(AnalyticsEvent(name, {
      for (final e in params.entries)
        if (e.value != null) e.key: e.value is bool ? ((e.value as bool) ? 1 : 0) : e.value!,
    }));
  }

  /// A screen the user is looking at.
  void screen(String name) => event('screen_view', {'screen_name': name});

  /// Segments every later event (e.g. the plan tier).
  void setUserProperty(String name, String value) =>
      analytics?.setUserProperty(name, value);

  /// Reports an error. [fatal] marks uncaught ones; handled errors are
  /// reported only when they look like bugs (see [ignore]).
  void error(Object error, StackTrace? stack, {bool fatal = false, String? where}) {
    if (!_enabled || ignore(error)) return;
    event('app_exception', {
      'fatal': fatal,
      'type': '${error.runtimeType}',
      'where': where,
    });
    final e = errors;
    if (e == null) return;
    unawaited(e.report(
      error,
      stack,
      service: 'peteca-$platform',
      version: version,
      fatal: fatal,
      where: where,
    ));
  }

  /// Times [body] and records [name] with `duration_ms` (plus [params]) when
  /// it succeeds.
  Future<T> timed<T>(String name, Future<T> Function() body,
      {Map<String, Object?> params = const {}}) async {
    final watch = Stopwatch()..start();
    final result = await body();
    event(name, {...params, 'duration_ms': watch.elapsedMilliseconds});
    return result;
  }

  Future<void> flush() async => analytics?.flush();

  /// Catches what nobody else did: framework errors (build, layout, paint)
  /// and uncaught async errors.
  void installCrashHandlers() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      error(details.exception, details.stack, fatal: true, where: details.library);
    };
    PlatformDispatcher.instance.onError = (e, stack) {
      debugPrint('Uncaught: $e\n$stack');
      error(e, stack, fatal: true);
      return true;
    };
  }

  /// Sends pending events when the app goes to the background, where it may
  /// be killed.
  AppLifecycleListener watchLifecycle() =>
      AppLifecycleListener(onHide: flush, onDetach: flush);
}
