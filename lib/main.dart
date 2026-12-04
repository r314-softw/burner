import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'auth/bot_check.dart';
import 'auth/captcha_solver.dart';
import 'auth/google_sign_in.dart';
import 'config/firebase_config.dart';
import 'desktop/desktop_integration.dart';
import 'desktop/window_frame.dart';
import 'nearby/device_identity.dart';
import 'nearby/nearby_radio.dart';
import 'nearby/nearby_settings.dart';
import 'notifications/app_notifier.dart';
import 'notifications/background_host.dart';
import 'nearby/nearby_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'services/account_service.dart';
import 'push/push_channel.dart';
import 'push/push_service.dart';
import 'support/support_service.dart';
import 'updates/update_checker.dart';
import 'updates/update_controller.dart';
import 'updates/update_installer.dart';
import 'billing/billing_api.dart';
import 'billing/plans_config.dart';
import 'billing/premium_store.dart';
import 'config/features.dart';
import 'config/web_access.dart';
import 'services/app_config_service.dart';
import 'ui/paywall_sheet.dart';
import 'services/auth_service.dart';
import 'services/drop_service.dart';
import 'services/firestore_client.dart';
import 'services/share_intake.dart';
import 'services/storage_client.dart';
import 'telemetry/analytics_client.dart';
import 'telemetry/error_reporter.dart';
import 'telemetry/telemetry.dart';
import 'telemetry/telemetry_config.dart';
import 'ui/errors.dart';
import 'util/codes.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  const config = FirebaseConfig.fromEnvironment;
  if (!config.isConfigured) {
    runApp(const SetupRequiredApp());
    return;
  }

  final started = Stopwatch()..start();
  final version = (await PackageInfo.fromPlatform()).version;
  final telemetry = Telemetry.instance = createTelemetry(config, version);
  telemetry.installCrashHandlers();
  // On the web, analytics waits for the cookie choice (CookieBanner).
  await telemetry.load(askFirst: kIsWeb);

  // Ubuntu/Windows: one fixed window size.
  await DesktopWindow.lockSize();

  final auth = AuthService(
    config,
    botCheck: BotCheck(config, solver: createCaptchaSolver(config)),
  );
  final account = AccountService(
    auth: auth,
    firestore: FirestoreClient(config, auth.idToken),
  );
  final drops = DropService(
    auth: auth,
    account: account,
    firestore: FirestoreClient(config, auth.idToken),
    storage: StorageClient(config, auth.idToken),
    publicFirestore: FirestoreClient.anonymous(config),
    publicStorage: StorageClient.anonymous(config),
  );
  final nearby = NearbyService(
    auth: auth,
    firestore: FirestoreClient(config, auth.idToken),
  );
  final identity = DeviceIdentity()..load();
  final nearbySettings = NearbySettings();
  await nearbySettings.load();
  // Android share sheet + Linux "burner file.pdf" / Open With.
  final shareIntake = ShareIntake()..start(args: args);

  // Web links look like https://host/?code=ABC234. On native builds
  // Uri.base is a file URI without a query, so this is null.
  final initialCode = DropCodes.parse(Uri.base.queryParameters['code'] ?? '');
  // Public links look like https://host/?p=<24-char token>; no sign-in.
  final publicToken = DropCodes.parsePublicToken(
    Uri.base.queryParameters['p'] ?? '',
  );

  final installer = createUpdateInstaller();
  // Closed beta on the deployed website (not localhost, desktop or Android).
  final webLocked = !await WebAccess.allowed(Uri.base);

  // Back from the AbacatePay page: https://host/?checkout=<orderId>.
  final checkout = Uri.base.queryParameters['checkout'];
  final initialCheckout =
      checkout != null && RegExp(r'^[A-Za-z0-9_]{10,64}$').hasMatch(checkout) ? checkout : null;

  final plans = PlansConfig.fromEnvironment;
  final billing = BillingApi(config, auth.idToken, plans: plans);
  final premium = Premium(
    store: createPremiumStore(billing, uid: () => auth.user?.uid),
    orders: OrderStatusReader(FirestoreClient(config, auth.idToken)),
    plans: plans,
  );

  final updates = installer.platform == null
      ? null
      : UpdateController(
          checker: UpdateChecker(
            currentVersion: version,
            platform: installer.platform!,
          ),
          installer: installer,
        );

  runApp(
    BurnerApp(
      config: config,
      auth: auth,
      drops: drops,
      initialCode: initialCode,
      initialCheckout: initialCheckout,
      webLocked: webLocked,
      publicToken: publicToken,
      premium: Features.paywallEnabled ? premium : null,
      account: account,
      appConfig: AppConfigService(FirestoreClient.anonymous(config)),
      nearbySettings: nearbySettings,
      notifier: createNotifier(),
      background: createBackgroundHost(),
      updates: updates,
      support: SupportService(
        auth: auth,
        firestore: FirestoreClient(config, auth.idToken),
        platform: identity.platform,
        appVersion: () async => version,
      ),
      google: Features.googleSignInEnabled
          ? createGoogleSignIn(config, GoogleClients.fromEnvironment)
          : null,
      push: PushService(
        auth: auth,
        firestore: FirestoreClient(config, auth.idToken),
        channel: createPushChannel(),
      ),
      shareIntake: shareIntake,
      nearby: nearby,
      radio: createNearbyRadio(),
      identity: identity,
      // Ubuntu: top-bar icon, close to tray, start with Ubuntu (no-op elsewhere).
      desktop: createDesktopIntegration(),
    ),
  );
  await auth.restore();
  telemetry.watchLifecycle();
  telemetry.event('app_start', {
    'startup_ms': started.elapsedMilliseconds,
    'signed_in': auth.isSignedIn,
    'public_link': publicToken != null,
    'via_share': shareIntake.pending != null,
  });
}

/// Analytics + crash reporting for this build; a no-op when
/// `config/firebase.env.json` doesn't set them up.
Telemetry createTelemetry(FirebaseConfig config, String version) {
  const t = TelemetryConfig.fromEnvironment;
  return Telemetry(
    platform: DeviceIdentity.currentPlatform(),
    version: version,
    analytics: t.analyticsEnabled
        ? AnalyticsClient(measurementId: t.measurementId, apiSecret: t.apiSecret)
        : null,
    errors: t.errorReporting
        ? ErrorReporter(projectId: config.projectId, apiKey: config.apiKey)
        : null,
    ignore: (e) => isNetworkError(e) || e is TimeoutException,
  );
}
