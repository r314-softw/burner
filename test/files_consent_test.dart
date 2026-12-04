import 'package:burner/config/firebase_config.dart';
import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/services/account_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:burner/ui/files_consent.dart';
import 'package:burner/ui/services_scope.dart';
import 'package:burner/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';
import 'support/fakes.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

void main() {
  late FakeFirebase fake;
  final results = <bool>[];

  Future<void> pump(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    results.clear();
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    fake = FakeFirebase();
    final client = fake.clientFor('u1', 'a@b.c');
    final auth = AuthService(config, client: client);
    await tester.runAsync(() => auth.signIn('a@b.c', 'secret1'));
    final firestore = FirestoreClient(config, auth.idToken, client: client);
    final x = appExtras(config, auth, client);
    await tester.pumpWidget(ServicesScope(
      config: config,
      auth: auth,
      account: AccountService(auth: auth, firestore: firestore),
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
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(await ensureFilesConsent(context)),
              child: const Text('send'),
            ),
          ),
        ),
      ),
    ));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('asks once, records the agreement, then never again', (tester) async {
    await pump(tester);
    await tester.tap(find.text('send'));
    await settle(tester);
    expect(find.text('Before your first send'), findsOneWidget);
    await tester.tap(find.text('I agree'));
    await settle(tester);
    expect(results, [true]);
    final profile = fake.docs['users/u1']!;
    expect(profile['filesConsentVersion'], {'integerValue': '${FilesConsentLimits.current}'});
    expect(profile['filesConsentAt'], isNotNull);

    await tester.tap(find.text('send'));
    await settle(tester);
    expect(find.text('Before your first send'), findsNothing);
    expect(results, [true, true]);
  });

  testWidgets('cancelling sends nothing and records nothing', (tester) async {
    await pump(tester);
    await tester.tap(find.text('send'));
    await settle(tester);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(results, [false]);
    expect(fake.docs['users/u1']?['filesConsentVersion'], isNull);
  });
}
