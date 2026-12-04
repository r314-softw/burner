import 'dart:io';
import 'dart:typed_data';

import 'package:burner/config/firebase_config.dart';
import 'package:burner/models/drop.dart';
import 'package:burner/services/account_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/dropmail_inbox.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

/// One device signed in to account u1.
class Device {
  Device(FakeFirebase fake) {
    final client = fake.clientFor('u1', 'a@b.c');
    auth = AuthService(config, client: client);
    final firestore = FirestoreClient(config, auth.idToken, client: client);
    account = AccountService(auth: auth, firestore: firestore);
    drops = DropService(
      auth: auth,
      account: account,
      firestore: firestore,
      storage: StorageClient(config, auth.idToken, client: client),
      publicFirestore: FirestoreClient.anonymous(config, client: client),
      publicStorage: StorageClient.anonymous(config, client: client),
    );
  }

  late final AuthService auth;
  late final AccountService account;
  late final DropService drops;
}

void main() {
  late FakeFirebase fake;
  late Device laptop;
  late Device phone;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fake = FakeFirebase();
    laptop = Device(fake);
    phone = Device(fake);
    await laptop.auth.signIn('a@b.c', 'secret1');
    await phone.auth.signIn('a@b.c', 'secret1');
  });

  void premium() {
    fake.docs['users/u1'] = {
      'tier': {'stringValue': 'clientPaid'},
      'planMb': {'integerValue': '80'},
      'planUntil': {'timestampValue': '2099-01-01T00:00:00Z'},
    };
  }

  test('free accounts are offered Premium instead of Dropmail', () async {
    await expectLater(
      laptop.drops.create(const DropRequest(text: 'hi', mailbox: true)),
      throwsA(isA<DropValidationException>()
          .having((e) => e.problem, 'problem', DropProblem.dropmailNeedsPremium)
          .having((e) => e.problem.isTierLimit, 'isTierLimit', isTrue)),
    );
  });

  test('a Dropmail item is private, lasts 7 days and reaches the other device', () async {
    premium();
    final dir = await Directory.systemTemp.createTemp('dropmail');
    addTearDown(() => dir.delete(recursive: true));
    final f = File('${dir.path}/notes.txt')..writeAsBytesSync(Uint8List(10));

    final sent = await laptop.drops.create(DropRequest(
      text: 'for later',
      files: [XFile(f.path)],
      mailbox: true,
      fromDevice: "Ana's laptop",
      // Ignored for Dropmail:
      isPublic: true,
      burnAfterRead: true,
      ttl: const Duration(minutes: 10),
    ));
    expect(sent.mailbox, isTrue);
    expect(sent.isPublic, isFalse);
    expect(sent.burnAfterRead, isFalse);
    expect(sent.expiresAt.difference(sent.createdAt), DropLimits.mailboxTtl);
    final stored = fake.docs['drops/${sent.code}']!;
    expect(stored['mailbox'], {'booleanValue': true});
    expect(stored['fromDevice'], {'stringValue': "Ana's laptop"});

    // Ordinary drops don't carry the Dropmail fields (older rules/apps).
    final plain = await laptop.drops.create(const DropRequest(text: 'code drop'));
    expect(fake.docs['drops/${plain.code}']!.containsKey('mailbox'), isFalse);

    final inbox = DropmailInbox(drops: phone.drops, uid: 'u1');
    final arrived = <Drop>[];
    inbox.onArrived = arrived.addAll;
    await inbox.setEnabled(true);
    addTearDown(inbox.dispose);
    expect(inbox.items.map((d) => d.code), [sent.code]);
    expect(inbox.unseen, 1);
    expect(arrived.single.fromDevice, "Ana's laptop");

    // A second check doesn't announce it again.
    await inbox.refresh();
    expect(arrived, hasLength(1));

    await inbox.markSeen(inbox.items.single);
    expect(inbox.unseen, 0);
    // Seen is remembered on this device.
    final again = DropmailInbox(drops: phone.drops, uid: 'u1');
    await again.setEnabled(true);
    addTearDown(again.dispose);
    expect(again.unseen, 0);
  });

  test('what this device sent is not new here, and removing deletes it everywhere', () async {
    premium();
    final inbox = DropmailInbox(drops: laptop.drops, uid: 'u1');
    final arrived = <Drop>[];
    inbox.onArrived = arrived.addAll;
    await inbox.setEnabled(true);
    addTearDown(inbox.dispose);

    final sent = await laptop.drops.create(const DropRequest(text: 'x', mailbox: true));
    inbox.noteSent(sent);
    await inbox.refresh();
    expect(inbox.unseen, 0);
    expect(arrived, isEmpty);

    await inbox.remove(sent);
    expect(inbox.items, isEmpty);
    expect(fake.docs.containsKey('drops/${sent.code}'), isFalse);
  });

  test('turned off, the inbox reads nothing', () async {
    premium();
    await laptop.drops.create(const DropRequest(text: 'x', mailbox: true));
    final inbox = DropmailInbox(drops: phone.drops, uid: 'u1');
    addTearDown(inbox.dispose);
    await inbox.refresh();
    expect(inbox.items, isEmpty);
    expect(inbox.enabled, isFalse);
  });
}
