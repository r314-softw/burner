import 'package:flutter/widgets.dart';

import '../auth/google_sign_in.dart';
import '../config/firebase_config.dart';
import '../desktop/desktop_integration.dart';
import 'paywall_sheet.dart';
import '../desktop/desktop_integration_stub.dart';
import '../models/drop.dart';
import '../services/account_service.dart';
import '../services/app_config_service.dart';
import '../services/auth_service.dart';
import '../nearby/device_identity.dart';
import '../nearby/nearby_radio.dart';
import '../nearby/nearby_settings.dart';
import '../notifications/app_notifier.dart';
import '../notifications/background_host.dart';
import '../nearby/nearby_service.dart';
import '../services/drop_service.dart';
import '../services/share_intake.dart';
import '../push/push_service.dart';
import '../support/support_service.dart';
import '../updates/update_controller.dart';
import 'locale_controller.dart';
import 'theme_controller.dart';

/// Makes the app services available to the widget tree.
class ServicesScope extends InheritedWidget {
  const ServicesScope({
    super.key,
    required this.config,
    required this.auth,
    required this.drops,
    required this.shareIntake,
    required this.nearby,
    required this.radio,
    required this.identity,
    this.localeController,
    this.themeController,
    this.desktopIntegration,
    this.account,
    this.appConfig,
    this.nearbySettings,
    this.notifier,
    this.background,
    this.updates,
    this.support,
    this.push,
    this.google,
    this.premium,
    required super.child,
  });

  final FirebaseConfig config;
  final AuthService auth;
  final DropService drops;

  /// Files/text shared into Peteca (Android share sheet, Linux arguments).
  final ShareIntake shareIntake;

  /// Nearby: Firestore side, Bluetooth radio and this device's name.
  final NearbyService nearby;
  final NearbyRadio radio;
  final DeviceIdentity identity;

  /// Tier limits and terms acceptance; null disables both (tests).
  final AccountService? account;

  /// Maintenance switch; null disables it (tests).
  final AppConfigService? appConfig;

  /// Stay visible / who can find me / trusted people; defaults when null.
  final NearbySettings? nearbySettings;

  /// Notifications outside the window; none when null (tests).
  final AppNotifier? notifier;

  /// Keeps the app alive in the background (Android service).
  final BackgroundHost? background;

  /// Self-update (Ubuntu and Windows); null where unsupported (tests).
  final UpdateController? updates;

  /// Support tickets; null hides them (tests).
  final SupportService? support;

  /// Peteca Premium purchases; null hides buying (tests, no paywall).
  final Premium? premium;

  /// Pushed Nearby requests (Android FCM); null without push (tests).
  final PushService? push;

  /// Google ID tokens for sign-in; null when Google sign-in is off here.
  final GoogleSignInSource? google;

  /// App language (system / en / es / pt).
  final LocaleController? localeController;

  /// Light / dark / system.
  final ThemeController? themeController;

  /// Ubuntu top-bar icon and window handling; a no-op elsewhere.
  final DesktopIntegration? desktopIntegration;

  DesktopIntegration get desktop => desktopIntegration ?? _noDesktop;
  static final _noDesktop = NoDesktopIntegration();

  static ServicesScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ServicesScope>();
    assert(scope != null, 'ServicesScope not found in context');
    return scope!;
  }

  /// Shareable link for [drop], or null when no web URL is known.
  ///
  /// Links go to `/s` (served by `web/share.html`), which gives messengers a
  /// "Someone sent you a peteca" preview and then forwards to the app.
  /// Private drops use `?code=`, public ones `?p=<token>`.
  String? linkFor(Drop drop) {
    final query = {drop.isPublic ? 'p' : 'code': drop.code};
    final base = config.webUrl.trim();
    if (base.isNotEmpty) {
      final uri = Uri.parse(base);
      return uri
          .replace(path: _sharePath(uri.path), queryParameters: query)
          .toString();
    }
    final here = Uri.base;
    if (here.scheme == 'http' || here.scheme == 'https') {
      return Uri(
        scheme: here.scheme,
        host: here.host,
        port: here.hasPort ? here.port : null,
        path: _sharePath(here.path),
        queryParameters: query,
      ).toString();
    }
    return null;
  }

  /// `/` -> `/s`, `/app/` -> `/app/s`, `/s` -> `/s` (already on the share page).
  static String _sharePath(String basePath) {
    var dir = basePath;
    if (dir.endsWith('/s') || dir.endsWith('/share.html')) {
      dir = dir.substring(0, dir.lastIndexOf('/') + 1);
    }
    if (!dir.endsWith('/')) dir = '$dir/';
    return '${dir}s';
  }

  @override
  bool updateShouldNotify(ServicesScope oldWidget) =>
      config != oldWidget.config ||
      auth != oldWidget.auth ||
      drops != oldWidget.drops ||
      shareIntake != oldWidget.shareIntake ||
      nearby != oldWidget.nearby ||
      radio != oldWidget.radio ||
      identity != oldWidget.identity ||
      localeController != oldWidget.localeController ||
      themeController != oldWidget.themeController ||
      desktopIntegration != oldWidget.desktopIntegration ||
      account != oldWidget.account ||
      nearbySettings != oldWidget.nearbySettings ||
      notifier != oldWidget.notifier ||
      background != oldWidget.background ||
      updates != oldWidget.updates ||
      support != oldWidget.support ||
      push != oldWidget.push ||
      google != oldWidget.google ||
      premium != oldWidget.premium ||
      appConfig != oldWidget.appConfig;
}
