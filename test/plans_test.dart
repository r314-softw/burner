import 'dart:convert';
import 'dart:io';

import 'package:burner/billing/payment_gateway.dart';
import 'package:burner/billing/plans_config.dart';
import 'package:burner/config/firebase_config.dart';
import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:burner/ui/paywall_sheet.dart';
import 'package:burner/ui/services_scope.dart';
import 'package:burner/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';
import 'support/fakes.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

Map<String, String> env({String month = '1990', String year = '0', String url = ''}) => {
      'PETECA_CURRENCY': 'brl',
      'PETECA_PLAN_PAID_NAME': 'Peteca Pro',
      'PETECA_PLAN_PAID_FEATURES': 'Files up to 100 MB| 2 GB per day |',
      'PETECA_PLAN_PAID_PRICE_MONTH_CENTS': month,
      'PETECA_PLAN_PAID_PRICE_YEAR_CENTS': year,
      'PETECA_PAYMENT_PROVIDER': 'AbacatePay',
      'PETECA_CHECKOUT_URL_MONTH': url,
    };

void main() {
  group('plans config', () {
    test('the committed plans file has every key the app reads', () {
      final file = jsonDecode(File('config/plans.env.json').readAsStringSync()) as Map;
      for (final key in [
        'PETECA_CURRENCY',
        'PETECA_PLAN_PAID_NAME',
        'PETECA_PLAN_PAID_FEATURES',
        'PETECA_PLAN_PAID_PRICE_MONTH_CENTS',
        'PETECA_PLAN_PAID_PRICE_YEAR_CENTS',
        'PETECA_PAYMENT_PROVIDER',
        'PETECA_CHECKOUT_URL_MONTH',
        'PETECA_CHECKOUT_URL_YEAR',
        'BURNER_PAYWALL_ENABLED',
      ]) {
        expect(file[key], isA<String>(), reason: '$key must be a string');
      }
    });

    test('prices of zero are hidden and features are trimmed', () {
      final plans = PlansConfig.parse(env());
      expect(plans.currency, 'BRL');
      expect(plans.paidFeatures, ['Files up to 100 MB', '2 GB per day']);
      expect(plans.prices.single.interval, BillingInterval.month);
      expect(plans.prices.single.amount, 19.90);
      expect(plans.paymentProvider, 'abacatepay');
    });

    test('without a checkout link the plan has a price but is not on sale', () {
      final plans = PlansConfig.parse(env());
      expect(plans.hasPaidPlan, isTrue);
      expect(plans.onSale, isFalse);
      expect(PlansConfig.parse(env(url: 'https://pay.example/x')).onSale, isTrue);
      expect(PlansConfig.parse(env(month: '0')).hasPaidPlan, isFalse);
    });
  });

  group('payment gateway', () {
    const buyer = Buyer(uid: 'u1', email: 'a@b.c');

    test('AbacatePay opens its payment link with the account attached', () async {
      Uri? opened;
      final gateway = AbacatePayGateway(launch: (uri) async {
        opened = uri;
        return true;
      });
      final option = PlansConfig.parse(env(url: 'https://pay.example/link?x=1')).prices.single;
      expect(await gateway.checkout(option, buyer), isTrue);
      expect(opened!.queryParameters, {'x': '1', 'externalId': 'u1', 'email': 'a@b.c'});
      expect(gatewayFor(PlansConfig.parse(env())).id, 'abacatepay');
    });

    test('nothing opens while there is no checkout link', () async {
      var launched = false;
      final gateway = AbacatePayGateway(launch: (_) async => launched = true);
      final option = PlansConfig.parse(env()).prices.single;
      expect(await gateway.checkout(option, buyer), isFalse);
      expect(launched, isFalse);
    });
  });

  testWidgets('the plans sheet shows the configured price and buys it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final fake = FakeFirebase();
    final client = fake.clientFor('u1', 'a@b.c');
    final auth = AuthService(config, client: client);
    await tester.runAsync(() => auth.signIn('a@b.c', 'secret1'));
    final x = appExtras(config, auth, client);
    Uri? opened;
    final gateway = AbacatePayGateway(launch: (uri) async {
      opened = uri;
      return true;
    });
    final plans = PlansConfig.parse(env(url: 'https://pay.example/link'));

    await tester.pumpWidget(ServicesScope(
      config: config,
      auth: auth,
      drops: DropService(
        auth: auth,
        firestore: FirestoreClient(config, auth.idToken, client: client),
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
              onPressed: () => showPaywall(context, config: plans, gateway: gateway),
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
    expect(find.text('Peteca Pro'), findsOneWidget);
    final price = find.textContaining('19,90');
    expect(price, findsOneWidget);
    expect(find.textContaining('mês'), findsOneWidget);

    await tester.tap(price);
    await tester.pump();
    expect(opened!.queryParameters['externalId'], 'u1');
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  });
}
