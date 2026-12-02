import 'package:flutter/material.dart';

import 'app.dart';
import 'auth/bot_check.dart';
import 'auth/captcha_solver.dart';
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
import 'services/app_config_service.dart';
import 'services/auth_service.dart';
import 'services/drop_service.dart';
import 'services/firestore_client.dart';
import 'services/share_intake.dart';
import 'services/storage_client.dart';
import 'util/codes.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  const config = FirebaseConfig.fromEnvironment;
  if (!config.isConfigured) {
    runApp(const SetupRequiredApp());
    return;
  }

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
  final updates = installer.platform == null
      ? null
      : UpdateController(
          checker: UpdateChecker(
            currentVersion: (await PackageInfo.fromPlatform()).version,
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
      publicToken: publicToken,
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
        appVersion: () async => (await PackageInfo.fromPlatform()).version,
      ),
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
}
