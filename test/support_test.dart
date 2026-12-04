import 'package:burner/config/firebase_config.dart';
import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:burner/support/support_contact.dart';
import 'package:burner/support/support_service.dart';
import 'package:burner/ui/help_page.dart';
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
  late AuthService auth;
  late SupportService support;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fake = FakeFirebase();
    final client = fake.clientFor('u1', 'ana@example.com');
    auth = AuthService(config, client: client);
    await auth.signIn('ana@example.com', 'secret1');
    support = SupportService(
      auth: auth,
      firestore: FirestoreClient(config, auth.idToken, client: client),
      platform: 'android',
      appVersion: () async => '1.7.0',
    );
  });

  test('a ticket is stored with the account, platform and version', () async {
    final ticket = await support.create(
      category: TicketCategory.bug,
      subject: '  Upload stuck  ',
      message: 'It stops at 99%',
    );
    final doc = fake.docs['tickets/${ticket.id}']!;
    expect(doc['uid'], {'stringValue': 'u1'});
    expect(doc['email'], {'stringValue': 'ana@example.com'});
    expect(doc['subject'], {'stringValue': 'Upload stuck'});
    expect(doc['category'], {'stringValue': 'bug'});
    expect(doc['platform'], {'stringValue': 'android'});
    expect(doc['appVersion'], {'stringValue': '1.7.0'});
    expect(doc['status'], {'stringValue': 'open'});
    expect(doc['createdAt'], isNotNull);
    expect(ticket.id, matches(RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{20}$')));

    final mine = await support.mine();
    expect(mine.single.reference, ticket.reference);
  });

  test('empty or too long tickets are refused before sending', () async {
    expect(
      () => support.create(category: TicketCategory.other, subject: ' ', message: 'x'),
      throwsA(isA<TicketValidationException>()),
    );
    expect(
      () => support.create(
          category: TicketCategory.other, subject: 'x', message: 'a' * (TicketLimits.maxMessage + 1)),
      throwsA(isA<TicketValidationException>()),
    );
    expect(fake.docs.keys.where((k) => k.startsWith('tickets/')), isEmpty);
  });

  test('email and Telegram links carry the ticket', () {
    const contact = SupportContact(email: 'help@peteca.app', telegram: '@peteca_help');
    final ticket = Ticket(
      id: 'ABCDEFGHJKLMNPQRSTUV',
      category: TicketCategory.billing,
      subject: 'Charged twice',
      message: 'Two PIX payments',
      status: TicketStatus.open,
      createdAt: DateTime(2026),
    );
    final mail = contact.emailUri(ticket, from: 'ana@example.com');
    expect(mail.scheme, 'mailto');
    expect(mail.path, 'help@peteca.app');
    expect(mail.query, contains('subject=%5BPeteca%20%23ABCDEF%5D%20Charged%20twice'));
    expect(Uri.decodeComponent(mail.query), contains('Two PIX payments'));

    final tg = contact.telegramUri(ticket, from: 'ana@example.com');
    expect(tg.toString(), startsWith('https://t.me/peteca_help?text='));
    expect(tg.queryParameters['text'], contains('#ABCDEF'));
    expect(const SupportContact(email: '', telegram: '').hasEmail, isFalse);
  });

  testWidgets('Help shows the FAQ and opens a ticket', (tester) async {
    final client = fake.clientFor('u1', 'ana@example.com');
    final x = appExtras(config, auth, client);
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
      support: support,
      child: MaterialApp(
        theme: BurnerTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HelpPage(contact: SupportContact(email: 'help@peteca.app', telegram: '')),
      ),
    ));
    await tester.pump();
    expect(find.text('How do I send files?'), findsOneWidget);
    expect(find.textContaining('25 MB per drop'), findsNothing, reason: 'collapsed');

    await tester.tap(find.text('What are the limits?'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('25 MB per drop'), findsOneWidget);

    await tester.ensureVisible(find.text('Open a ticket'));
    await tester.pump();
    await tester.tap(find.text('Open a ticket'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.enterText(find.byType(TextField).at(0), 'Help');
    await tester.enterText(find.byType(TextField).at(1), 'Nothing works');
    await tester.runAsync(() async {
      await tester.tap(find.text('Send ticket'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('created'), findsOneWidget);
    expect(find.text('Send by email'), findsOneWidget);
    expect(find.text('Send on Telegram'), findsNothing, reason: 'no Telegram configured');
  });
}
