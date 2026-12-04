import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'auth/google_sign_in.dart';
import 'config/firebase_config.dart';
import 'desktop/window_frame.dart';
import 'desktop/desktop_integration.dart';
import 'l10n/app_localizations.dart';
import 'nearby/device_identity.dart';
import 'nearby/nearby_radio.dart';
import 'nearby/nearby_settings.dart';
import 'notifications/app_notifier.dart';
import 'notifications/background_host.dart';
import 'nearby/nearby_service.dart';
import 'push/push_service.dart';
import 'support/support_service.dart';
import 'telemetry/telemetry.dart';
import 'ui/cookie_banner.dart';
import 'updates/update_controller.dart';
import 'services/account_service.dart';
import 'services/app_config_service.dart';
import 'services/auth_service.dart';
import 'services/drop_service.dart';
import 'services/share_intake.dart';
import 'ui/auth_screen.dart';
import 'ui/beta.dart';
import 'ui/home_screen.dart';
import 'ui/paywall_sheet.dart';
import 'ui/locale_controller.dart';
import 'ui/theme_controller.dart';
import 'ui/maintenance_gate.dart';
import 'ui/public_receive_screen.dart';
import 'ui/services_scope.dart';
import 'ui/splash_screen.dart';
import 'ui/terms_gate.dart';
import 'ui/theme.dart';

class BurnerApp extends StatefulWidget {
  const BurnerApp({
    super.key,
    required this.config,
    required this.auth,
    required this.drops,
    this.initialCode,
    this.publicToken,
    required this.shareIntake,
    required this.nearby,
    required this.radio,
    required this.identity,
    this.desktop,
    this.localeController,
    this.themeController,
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
    this.initialCheckout,
    this.webLocked = false,
  });

  final ShareIntake shareIntake;
  final NearbyService nearby;
  final NearbyRadio radio;
  final DeviceIdentity identity;

  /// Ubuntu top-bar integration; null (no-op) elsewhere and in tests.
  final DesktopIntegration? desktop;

  /// App language; a fresh one (system default) when null.
  final LocaleController? localeController;

  /// Light / dark / system; a fresh one (system, then the saved choice) when null.
  final ThemeController? themeController;

  /// Tier limits and terms of use; null skips both (tests).
  final AccountService? account;

  /// Maintenance switch; null skips it (tests).
  final AppConfigService? appConfig;

  /// Nearby preferences, notifications and the Android background service;
  /// all optional so tests can leave them out.
  final NearbySettings? nearbySettings;
  final AppNotifier? notifier;
  final BackgroundHost? background;

  /// Checks GitHub for new releases on Ubuntu and Windows.
  final UpdateController? updates;

  /// Support tickets (Help & support).
  final SupportService? support;

  /// Pushed Nearby requests (Android FCM); null without push (tests).
  final PushService? push;

  /// "Continue with Google"; null hides it (off, or not set up here).
  final GoogleSignInSource? google;

  /// Peteca Premium purchases; null hides buying.
  final Premium? premium;

  /// The deployed website during the closed beta, opened without the access
  /// key: only public links work, everything else shows [ClosedBetaPage].
  final bool webLocked;

  /// Order id from `?checkout=` (back from the AbacatePay page on the web):
  /// Home opens the Premium sheet waiting for it.
  final String? initialCheckout;

  final FirebaseConfig config;
  final AuthService auth;
  final DropService drops;
  final String? initialCode;

  /// Token from a public link (`?p=`). Shows the no-sign-in receive screen
  /// instead of the normal app until the visitor leaves it.
  final String? publicToken;

  @override
  State<BurnerApp> createState() => _BurnerAppState();
}

class _BurnerAppState extends State<BurnerApp> {
  late String? _publicToken = widget.publicToken;
  late final LocaleController _locale = widget.localeController ?? (LocaleController()..load());
  late final ThemeController _theme = widget.themeController ?? (ThemeController()..load());

  @override
  Widget build(BuildContext context) {
    final auth = widget.auth;
    return ServicesScope(
      config: widget.config,
      auth: auth,
      drops: widget.drops,
      shareIntake: widget.shareIntake,
      nearby: widget.nearby,
      radio: widget.radio,
      identity: widget.identity,
      localeController: _locale,
      themeController: _theme,
      desktopIntegration: widget.desktop,
      account: widget.account,
      appConfig: widget.appConfig,
      nearbySettings: widget.nearbySettings,
      notifier: widget.notifier,
      background: widget.background,
      updates: widget.updates,
      support: widget.support,
      push: widget.push,
      google: widget.google,
      premium: widget.premium,
      child: ListenableBuilder(
        listenable: Listenable.merge([_locale, _theme]),
        builder: (context, _) => MaterialApp(
          onGenerateTitle: (context) => context.l10n.appTitle,
          debugShowCheckedModeBanner: false,
          theme: BurnerTheme.light(),
          darkTheme: BurnerTheme.dark(),
          themeMode: _theme.mode,
          locale: _locale.locale,
          builder: (context, child) => buildWindowFrame(
            kIsWeb
                ? BetaRibbon(
                    child: CookieBanner(telemetry: Telemetry.instance, child: child!),
                  )
                : child!,
            enabled: widget.desktop?.customFrame ?? false,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: (device, supported) =>
              LocaleController.resolve(device, supported),
          home: MaintenanceGate(
            service: widget.appConfig,
            child: _publicToken != null
              ? PublicReceiveScreen(
                  token: _publicToken!,
                  onLeave: () => setState(() => _publicToken = null),
                )
              : widget.webLocked
              ? const ClosedBetaPage()
              : ListenableBuilder(
                  listenable: auth,
                  builder: (context, _) {
                    final Widget page;
                    if (auth.isRestoring) {
                      page = const SplashScreen();
                    } else if (!auth.isSignedIn) {
                      page = const AuthScreen();
                    } else {
                      // Keyed by uid so switching accounts resets all page state.
                      page = TermsGate(
                        key: ValueKey(auth.user!.uid),
                        account: widget.account,
                        child: HomeScreen(
                          key: ValueKey(auth.user!.uid),
                          initialCode: widget.initialCode,
                          initialCheckout: widget.initialCheckout,
                        ),
                      );
                    }
                    // Splash → sign-in → home cross-fade instead of cutting.
                    return AnimatedSwitcher(
                      duration: Motion.of(context, Motion.slow),
                      switchInCurve: Curves.easeOutCubic,
                      child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
                    );
                  },
                ),
          ),
        ),
      ),
    );
  }
}

/// Shown when the app was built without Firebase settings.
class SetupRequiredApp extends StatelessWidget {
  const SetupRequiredApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: BurnerTheme.light(),
      darkTheme: BurnerTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: (device, supported) =>
          LocaleController.resolve(device, supported),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.settings_suggest_outlined, size: 48),
                    const SizedBox(height: 16),
                    Text(context.l10n.setupTitle,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Text(
                      '${context.l10n.setupBody}\n\n'
                      'flutter run --dart-define-from-file=config/firebase.env.json',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
