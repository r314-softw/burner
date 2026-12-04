// Renders every screen of Peteca at a desktop and a phone size and saves
// PNGs to assets/screencapture/. It runs the real widgets against the
// in-memory FakeFirebase with sample data, so no account or network is used.
//
//   flutter test tool/screenshots
//
// SHOTS_BRIGHTNESS=light renders the light theme instead, and SHOTS_OUT
// writes somewhere else (e.g. a scratch folder for a quick look).
//
// Not part of the normal `flutter test` run (it lives outside test/).

// ignore_for_file: invalid_use_of_visible_for_testing_member, use_build_context_synchronously

import 'dart:io';
import 'dart:ui' as ui;

import 'package:burner/app.dart';
import 'package:burner/billing/plans_config.dart';
import 'package:burner/billing/premium_catalog.dart';
import 'package:burner/billing/premium_store.dart';
import 'package:burner/config/firebase_config.dart';
import 'package:burner/models/drop.dart';
import 'package:burner/nearby/device_identity.dart';
import 'package:burner/nearby/handshake.dart';
import 'package:burner/nearby/nearby_radio.dart';
import 'package:burner/nearby/nearby_service.dart';
import 'package:burner/nearby/nearby_settings.dart';
import 'package:burner/services/account_service.dart';
import 'package:burner/services/app_config_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/share_intake.dart';
import 'package:burner/services/storage_client.dart';
import 'package:burner/support/support_contact.dart';
import 'package:burner/support/support_service.dart';
import 'package:burner/ui/delete_account_dialog.dart';
import 'package:burner/ui/help_page.dart';
import 'package:burner/ui/home_screen.dart';
import 'package:burner/ui/paywall_sheet.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/support/fake_firebase.dart';
import '../../test/support/fakes.dart';

const config = FirebaseConfig(
  apiKey: 'k',
  projectId: 'p',
  storageBucket: 'b',
  webUrl: 'https://peteca.app',
);
final outDir = Platform.environment['SHOTS_OUT'] ?? 'assets/screencapture';
final brightness = Platform.environment['SHOTS_BRIGHTNESS'] == 'light'
    ? Brightness.light
    : Brightness.dark;
final _shotKey = GlobalKey();

/// Logical sizes: a laptop window and a mid-size phone.
const sizes = {'desktop': Size(1280, 800), 'mobile': Size(390, 844)};

const plans = PlansConfig(env: PaymentEnv.production);

/// Shows the sheet without opening a real checkout.
class _ScreenshotStore extends PremiumStore {
  @override
  bool get usesPlay => false;

  @override
  Future<String> buy(PremiumPlan plan) async => 'screenshot0001';
}

/// A signed-in account on [fb] with its services.
class Account {
  Account(this.fb, this.uid, this.email);

  final FakeFirebase fb;
  final String uid;
  final String email;
  late final client = fb.clientFor(uid, email);
  late final auth = AuthService(config, client: client);
  late final firestore = FirestoreClient(config, auth.idToken, client: client);
  late final account = AccountService(auth: auth, firestore: firestore);
  late final drops = DropService(
    auth: auth,
    account: account,
    firestore: firestore,
    storage: StorageClient(config, auth.idToken, client: client),
    publicFirestore: FirestoreClient.anonymous(config, client: client),
    publicStorage: StorageClient.anonymous(config, client: client),
  );
  late final nearby = NearbyService(auth: auth, firestore: firestore);
}

/// The photo is a real (small) picture so Send shows its thumbnail; the
/// rest is filler of the stated size.
XFile sample(String name, int kb, String type) => XFile.fromData(
      name == 'beach-trip.jpg'
          ? File('tool/screenshots/beach-trip.jpg').readAsBytesSync()
          : Uint8List(kb * 1024),
      name: name,
      path: '/tmp/$name',
      mimeType: type,
      length: kb * 1024,
    );

const sampleSizes = [2840, 812, 18300];

final sampleFiles = [
  sample('beach-trip.jpg', 2840, 'image/jpeg'),
  sample('Q4 report.pdf', 812, 'application/pdf'),
  sample('demo.mp4', 18300, 'video/mp4'),
];

class Scene {
  Scene(this.tester);

  final WidgetTester tester;
  final fb = FakeFirebase();
  late final ana = Account(fb, 'ana', 'ana@example.com');
  late final bo = Account(fb, 'bo', 'bo@example.com');
  final radio = FakeRadio();
  final intake = ShareIntake(isAndroid: false);

  Future<void> async(Future<void> Function() f) async => tester.runAsync(f);

  /// Ana has accepted the terms (and how files are handled) and has a few
  /// drops in her history.
  Future<void> seed({bool withHistory = true}) async {
    await async(() async {
      await ana.auth.restore();
      await bo.auth.restore();
      await ana.auth.signIn(ana.email, 'secret1');
      await bo.auth.signIn(bo.email, 'secret1');
      await ana.account.acceptTerms();
      await bo.account.acceptTerms();
      await ana.account.acceptFilesConsent();
      await bo.account.acceptFilesConsent();
      if (withHistory) {
        await ana.drops.create(DropRequest(
          files: sampleFiles.take(2).toList(),
          ttl: const Duration(days: 1),
        ));
        await ana.drops.create(const DropRequest(
          text: 'Wi-Fi: Peteca-5G · password: ember-ember-42',
          ttl: Duration(hours: 1),
          burnAfterRead: true,
        ));
        await ana.drops.create(DropRequest(
          files: [sample('slides.key', 5400, 'application/octet-stream')],
          ttl: const Duration(days: 7),
          isPublic: true,
        ));
      }
    });
  }

  Future<void> pumpApp({String? publicToken, bool signedIn = true}) async {
    if (!signedIn) await async(ana.auth.signOut);
    final identity = DeviceIdentity(platform: 'linux');
    await async(() => identity.rename("Ana's laptop"));
    await tester.pumpWidget(RepaintBoundary(
      key: _shotKey,
      child: BurnerApp(
        config: config,
        auth: ana.auth,
        drops: ana.drops,
        publicToken: publicToken,
        shareIntake: intake,
        nearby: ana.nearby,
        radio: radio,
        identity: identity,
        account: ana.account,
        appConfig: AppConfigService(FirestoreClient.anonymous(config, client: ana.client)),
        nearbySettings: NearbySettings(stayVisible: false),
        premium: Premium(
          store: _ScreenshotStore(),
          orders: OrderStatusReader(ana.firestore),
          plans: plans,
        ),
        support: SupportService(
          auth: ana.auth,
          firestore: ana.firestore,
          platform: 'linux',
          appVersion: () async => '1.9.0',
        ),
      ),
    ));
    await settle();
  }

  /// Lets network fakes, entrance animations and looping widgets move on.
  Future<void> settle([int frames = 14]) async {
    for (var i = 0; i < frames; i++) {
      await async(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  BuildContext get home => tester.element(find.byType(HomeScreen));

  Future<void> tap(Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.pump();
    await tester.tap(f.first, warnIfMissed: false);
    await settle();
  }

  Future<void> tab(String label) => tap(find.text(label));

  Future<void> shot(String name) async {
    final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ratio = tester.view.devicePixelRatio;
    await async(() async {
      final image = await boundary.toImage(pixelRatio: ratio);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$outDir/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Future<void> scrollToTop() async {
    for (final state in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
      if (state.position.pixels > 0) state.position.jumpTo(0);
    }
    await settle(6);
  }

  /// Leaves the app so its timers (polling, countdowns) stop.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 5));
    }
    // Must be undone inside the test body, or the binding complains.
    debugDefaultTargetPlatformOverride = null;
  }
}

Future<void> loadFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  final inter = FontLoader('Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(read('assets/fonts/Inter-$w.ttf'));
  }
  await inter.load();
  await (FontLoader('JetBrainsMono')..addFont(read('assets/fonts/JetBrainsMono-Bold.ttf'))).load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  await (FontLoader('MaterialIcons')
        ..addFont(read('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')))
      .load();
}

void main() {
  setUpAll(loadFonts);

  for (final entry in sizes.entries) {
    final form = entry.key;

    Future<Scene> start(WidgetTester tester, {bool withHistory = true}) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = entry.value * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      // Desktop shots as the Ubuntu app, phone shots as Android.
      debugDefaultTargetPlatformOverride =
          form == 'desktop' ? TargetPlatform.linux : TargetPlatform.android;
      final scene = Scene(tester);
      await scene.seed(withHistory: withHistory);
      return scene;
    }

    group(form, () {
      testWidgets('splash', (tester) async {
        final s = await start(tester, withHistory: false);
        final fresh = AuthService(config, client: s.ana.client);
        await tester.pumpWidget(RepaintBoundary(
          key: _shotKey,
          child: BurnerApp(
            config: config,
            auth: fresh,
            drops: s.ana.drops,
            shareIntake: s.intake,
            nearby: s.ana.nearby,
            radio: s.radio,
            identity: DeviceIdentity(platform: 'linux'),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 600));
        await s.shot('$form-00-splash');
        await s.close();
      });

      testWidgets('sign in', (tester) async {
        final s = await start(tester, withHistory: false);
        await s.pumpApp(signedIn: false);
        await s.shot('$form-01-sign-in');
        await s.close();
      });

      testWidgets('terms of use', (tester) async {
        final s = await start(tester, withHistory: false);
        s.fb.docs.remove('users/ana');
        await s.pumpApp();
        await s.shot('$form-02-terms');
        await s.close();
      });

      testWidgets('maintenance', (tester) async {
        final s = await start(tester, withHistory: false);
        s.fb.docs['config/app'] = {
          'maintenance': {'booleanValue': true},
          'message': {'stringValue': 'Upgrading storage. Back in about 20 minutes.'},
        };
        await s.pumpApp();
        await s.shot('$form-03-maintenance');
        await s.close();
      });

      testWidgets('send', (tester) async {
        final s = await start(tester);
        await s.pumpApp();
        await s.shot('$form-04-send');

        s.intake.offer(SharedPayload(files: sampleFiles));
        await s.settle();
        await s.shot('$form-05-send-files');

        await s.tap(find.textContaining('Create drop'));
        await s.settle(20);
        await s.scrollToTop();
        await s.shot('$form-06-send-code');
        await s.close();
      });

      testWidgets('receive', (tester) async {
        final s = await start(tester);
        late Drop drop;
        await s.async(() async {
          drop = await s.bo.drops.create(DropRequest(
            text: 'Here are the photos from Saturday!',
            files: sampleFiles,
            ttl: const Duration(hours: 1),
          ));
        });
        await s.pumpApp();
        await s.tab('Receive');
        await s.shot('$form-07-receive');

        await tester.enterText(find.byType(TextField).first, drop.code);
        await s.settle(4);
        await s.tap(find.text('Open drop'));
        await s.settle(20);
        await s.shot('$form-08-receive-drop');
        await s.close();
      });

      testWidgets('my drops', (tester) async {
        final s = await start(tester);
        await s.pumpApp();
        await s.tab('My drops');
        await s.settle(20);
        await s.shot('$form-09-my-drops');
        await s.close();
      });

      testWidgets('account menu', (tester) async {
        final s = await start(tester);
        await s.pumpApp();
        await s.tap(find.byWidgetPredicate(
          (w) => w is Tooltip && (w.message ?? '').startsWith('Account'),
        ));
        await s.shot('$form-10-account-menu');
        await s.close();
      });

      testWidgets('help', (tester) async {
        final s = await start(tester);
        await s.pumpApp();
        HelpPage.open(s.home);
        await s.settle(20);
        await s.shot('$form-11-help');

        final ctx = tester.element(find.byType(HelpPage));
        showTicketSheet(ctx, contact: const SupportContact(email: 'help@peteca.app', telegram: '@peteca_help'));
        await s.settle(20);
        await s.shot('$form-12-help-ticket');
        await s.close();
      });

      testWidgets('plans', (tester) async {
        final s = await start(tester);
        await s.pumpApp();
        showPaywall(s.home);
        await s.settle(20);
        await s.shot('$form-13-plans');
        await s.close();
      });

      testWidgets('delete account', (tester) async {
        final s = await start(tester);
        await s.pumpApp();
        showDeleteAccountDialog(s.home);
        await s.settle(20);
        await s.shot('$form-14-delete-account');
        await s.close();
      });

      testWidgets('nearby: visible and an incoming request', (tester) async {
        final s = await start(tester);
        await s.pumpApp();
        await s.tab('Receive');
        await s.tap(find.text('Be visible'));
        await s.settle(20);
        await s.shot('$form-15-nearby-visible');

        final beaconId = s.fb.docs.keys
            .firstWhere((k) => k.startsWith('nearby/'))
            .substring('nearby/'.length);
        await s.async(() async {
          final device = await s.bo.nearby.lookup(beaconId);
          await s.bo.nearby.request(
            device: device!,
            fromName: "Bo's phone",
            fileCount: sampleFiles.length,
            totalBytes: sampleSizes.fold(0, (sum, kb) => sum + kb * 1024),
            hasText: true,
            files: [
              for (var i = 0; i < sampleFiles.length; i++)
                RequestFile(
                  name: sampleFiles[i].name,
                  type: sampleFiles[i].mimeType ?? '',
                  size: sampleSizes[i] * 1024,
                ),
            ],
          );
        });
        await tester.pump(const Duration(seconds: 4));
        await s.settle(20);
        await s.shot('$form-16-nearby-request');
        await s.close();
      });

      testWidgets('nearby: send to a device', (tester) async {
        final s = await start(tester);
        const boBeacon = 'a1b2c3d4e5f6a1b2c3d4e5f6';
        await s.async(() async {
          await s.bo.nearby.publishBeacon(
            beaconId: boBeacon,
            deviceName: "Bo's phone",
            platform: 'android',
          );
        });
        await s.pumpApp();
        s.intake.offer(SharedPayload(files: sampleFiles.take(2).toList()));
        await s.settle();
        await s.tap(find.text('Send to a nearby device'));
        await s.settle(6);
        s.radio.sightings.add(const RadioSighting(beaconId: boBeacon, rssi: -52));
        await s.settle(20);
        await s.shot('$form-17-nearby-send');
        Navigator.of(s.home).pop();
        await s.settle(20);
        await s.close();
      });

      testWidgets('public link', (tester) async {
        final s = await start(tester);
        late Drop drop;
        await s.async(() async {
          drop = await s.bo.drops.create(DropRequest(
            files: [sample('invitation.pdf', 640, 'application/pdf')],
            isPublic: true,
          ));
        });
        await s.pumpApp(publicToken: drop.code, signedIn: false);
        await s.settle(20);
        await s.shot('$form-18-public-link');
        await s.close();
      });
    });
  }
}
