import 'dart:convert';
import 'dart:io';

import 'package:burner/billing/billing_api.dart';
import 'package:burner/billing/plans_config.dart';
import 'package:burner/billing/premium_catalog.dart';
import 'package:burner/billing/premium_store.dart';
import 'package:burner/config/firebase_config.dart';
import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/services/account_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:burner/ui/paywall_sheet.dart';
import 'package:burner/ui/services_scope.dart';
import 'package:burner/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';
import 'support/fakes.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

/// A store that hands out [orderId] without opening anything.
class FakeStore extends PremiumStore {
  FakeStore({this.orderId = 'order123456', this.error});
  final String orderId;
  final BillingException? error;
  final bought = <PremiumPlan>[];

  @override
  bool get usesPlay => false;

  @override
  Future<String> buy(PremiumPlan plan) async {
    bought.add(plan);
    if (error != null) throw error!;
    return orderId;
  }
}

void main() {
  group('catalog', () {
    test('3 sizes x 3 lengths, with the agreed 3-month prices', () {
      expect(PremiumCatalog.plans, hasLength(9));
      expect(PremiumCatalog.plan(80, 3).cents, 1490);
      expect(PremiumCatalog.plan(150, 3).cents, 1990);
      expect(PremiumCatalog.plan(250, 3).cents, 2490);
      expect(PremiumCatalog.byId('premium_150_6m')!.cents, 3490);
      expect(PremiumCatalog.byId('nope'), isNull);
    });

    test('longer plans cost less per month and never more than bigger sizes', () {
      for (final mb in PremiumCatalog.levels) {
        final perMonth = [for (final m in PremiumCatalog.durations) PremiumCatalog.plan(mb, m).monthlyAmount];
        expect(perMonth, orderedEquals([...perMonth]..sort((a, b) => b.compareTo(a))));
      }
      for (final m in PremiumCatalog.durations) {
        final prices = [for (final mb in PremiumCatalog.levels) PremiumCatalog.plan(mb, m).cents];
        expect(prices, orderedEquals([...prices]..sort()));
      }
      expect(PremiumCatalog.savingPercent(PremiumCatalog.plan(80, 3)), 0);
      expect(PremiumCatalog.savingPercent(PremiumCatalog.plan(80, 6)), 13);
      expect(PremiumCatalog.savingPercent(PremiumCatalog.plan(250, 12)), 25);
    });

    test('matches the payment functions (functions/catalog.js)', () {
      final js = File('functions/catalog.js').readAsStringSync();
      for (final mb in PremiumCatalog.levels) {
        final row = RegExp('\\[$mb, \\{3: (\\d+), 6: (\\d+), 12: (\\d+)\\}\\]').firstMatch(js);
        expect(row, isNotNull, reason: 'functions/catalog.js has no row for $mb MB');
        expect([for (var i = 1; i <= 3; i++) int.parse(row!.group(i)!)],
            [for (final m in PremiumCatalog.durations) PremiumCatalog.plan(mb, m).cents]);
      }
    });
  });

  group('plans config', () {
    test('the committed plans files have every key the app reads', () {
      for (final path in ['config/plans.env.json', 'config/plans.sandbox.env.json']) {
        final file = jsonDecode(File(path).readAsStringSync()) as Map;
        for (final key in [
          'BURNER_PAYWALL_ENABLED',
          'PETECA_CURRENCY',
          'PETECA_PAYMENT_ENV',
          'PETECA_ANDROID_BILLING',
        ]) {
          expect(file[key], isA<String>(), reason: '$path: $key must be a string');
        }
      }
      final release = jsonDecode(File('config/plans.env.json').readAsStringSync()) as Map;
      expect(release['PETECA_PAYMENT_ENV'], 'production',
          reason: 'release builds (tool/release.sh) must charge for real');
    });

    test('parses environments and the Android store, defaulting safely', () {
      final p = PlansConfig.parse({
        'PETECA_CURRENCY': 'brl',
        'PETECA_PAYMENT_ENV': 'Production',
        'PETECA_ANDROID_BILLING': 'abacatepay',
      });
      expect(p.currency, 'BRL');
      expect(p.env, PaymentEnv.production);
      expect(p.androidBilling, AndroidBilling.abacatepay);
      expect(p.functionsRegion, 'southamerica-east1');
      final d = PlansConfig.parse(const {});
      expect(d.env, PaymentEnv.sandbox);
      expect(d.androidBilling, AndroidBilling.play);
    });
  });

  group('billing api', () {
    test('creates a checkout with the ID token and the build environment', () async {
      late http.Request sent;
      final api = BillingApi(
        config,
        () async => 'tok',
        plans: const PlansConfig(env: PaymentEnv.sandbox),
        client: MockClient((r) async {
          sent = r;
          return http.Response(jsonEncode({'orderId': 'o1', 'url': 'https://pay.example/c'}), 200);
        }),
      );
      final c = await api.createCheckout('premium_80_3m');
      expect(sent.url.toString(), 'https://southamerica-east1-p.cloudfunctions.net/createCheckout');
      expect(sent.headers['Authorization'], 'Bearer tok');
      expect(jsonDecode(sent.body), {'planId': 'premium_80_3m', 'env': 'sandbox'});
      expect(c.orderId, 'o1');
      expect(c.url.host, 'pay.example');
    });

    test('turns function errors into codes', () async {
      final api = BillingApi(
        config,
        () async => 'tok',
        plans: const PlansConfig(),
        client: MockClient((_) async => http.Response('{"error":"testers_only"}', 403)),
      );
      await expectLater(
        api.createCheckout('premium_80_3m'),
        throwsA(isA<BillingException>().having((e) => e.code, 'code', 'testers_only')),
      );
    });

    test('AbacatePay store opens the checkout page and returns the order', () async {
      Uri? opened;
      final api = BillingApi(
        config,
        () async => 'tok',
        plans: const PlansConfig(),
        client: MockClient((_) async =>
            http.Response(jsonEncode({'orderId': 'o1', 'url': 'https://pay.example/c'}), 200)),
      );
      final store = AbacatePayStore(api, launch: (u) async {
        opened = u;
        return true;
      });
      expect(await store.buy(PremiumCatalog.plan(150, 6)), 'o1');
      expect(opened.toString(), 'https://pay.example/c');
    });

    test('the Play account hash matches the server', () {
      // Same value as functions/test/billing.test.js.
      expect(PlayStore.accountHash('abc'),
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    });
  });

  group('premium sheet', () {
    late FakeFirebase fake;
    late AuthService auth;
    late http.Client client;

    Future<void> pumpSheet(WidgetTester tester, FakeStore store, {String? watchOrder}) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      fake = FakeFirebase();
      client = fake.clientFor('u1', 'a@b.c');
      auth = AuthService(config, client: client);
      await tester.runAsync(() => auth.signIn('a@b.c', 'secret1'));
      final x = appExtras(config, auth, client);
      final firestore = FirestoreClient(config, auth.idToken, client: client);
      final account = AccountService(auth: auth, firestore: firestore);
      await tester.runAsync(account.load);
      await tester.pumpWidget(ServicesScope(
        config: config,
        auth: auth,
        account: account,
        premium: Premium(
          store: store,
          orders: OrderStatusReader(firestore),
          plans: const PlansConfig(env: PaymentEnv.sandbox),
        ),
        drops: DropService(
          auth: auth,
          firestore: firestore,
          storage: StorageClient(config, auth.idToken, client: client),
          publicFirestore: FirestoreClient.anonymous(config, client: client),
          publicStorage: StorageClient.anonymous(config, client: client),
        ),
        shareIntake: x.shareIntake,
        nearby: x.nearby,
        radio: x.radio,
        identity: x.identity,
        child: MaterialApp(
          theme: BurnerTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPaywall(context, watchOrder: watchOrder),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('buys the chosen plan and waits until it is paid', (tester) async {
      final store = FakeStore();
      await pumpSheet(tester, store);
      expect(find.text('Peteca Premium'), findsOneWidget);
      expect(find.textContaining('Modo de teste'), findsOneWidget);

      await tester.tap(find.text('250 MB'));
      await tester.pump();
      await tester.tap(find.text('1 ano'));
      await tester.pump();
      expect(find.textContaining('74,90'), findsWidgets);

      await tester.tap(find.textContaining('Pagar'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(store.bought.single.id, 'premium_250_12m');
      expect(find.textContaining('Aguardando'), findsOneWidget);

      // The webhook marks the order paid and switches the plan on.
      fake.docs['orders/order123456'] = {
        'uid': {'stringValue': 'u1'},
        'status': {'stringValue': 'paid'},
      };
      fake.docs['users/u1'] = {
        'tier': {'stringValue': 'clientPaid'},
        'planMb': {'integerValue': '250'},
        'planUntil': {'timestampValue': '2099-01-01T00:00:00Z'},
      };
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(seconds: 4));
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('Premium ativado'), findsOneWidget);
      expect(find.textContaining('Premium 250 MB'), findsOneWidget);
      await tester.tap(find.text('Pronto'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    });

    testWidgets('explains why a test payment was refused', (tester) async {
      await pumpSheet(tester, FakeStore(error: const BillingException('testers_only')));
      await tester.tap(find.textContaining('Pagar'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('só para testadores'), findsOneWidget);
      await tester.tap(find.text('Fechar'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    });

    testWidgets('opens waiting for an order coming back from the checkout page', (tester) async {
      await pumpSheet(tester, FakeStore(), watchOrder: 'orderFromUrl1');
      expect(find.textContaining('Aguardando'), findsOneWidget);
      await tester.tap(find.text('Fechar'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    });
  });
}
