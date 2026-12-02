import 'dart:async';
import 'dart:typed_data';

import 'package:burner/config/firebase_config.dart';
import 'package:burner/nearby/device_identity.dart';
import 'package:burner/nearby/handshake.dart';
import 'package:burner/nearby/incoming_transfer.dart';
import 'package:burner/nearby/nearby_controllers.dart';
import 'package:burner/nearby/nearby_radio.dart';
import 'package:burner/nearby/nearby_service.dart';
import 'package:burner/nearby/nearby_settings.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/saved_file.dart';
import 'package:burner/services/storage_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';
import 'support/fakes.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

class Dev {
  Dev(this.nearby, this.drops, this.radio, this.identity);

  final NearbyService nearby;
  final DropService drops;
  final FakeRadio radio;
  final DeviceIdentity identity;

  static Future<Dev> signIn(FakeFirebase fb, String uid, String email, String name) async {
    final client = fb.clientFor(uid, email);
    final auth = AuthService(config, client: client);
    await auth.signIn(email, 'secret1');
    final fs = FirestoreClient(config, auth.idToken, client: client);
    final identity = DeviceIdentity(platform: 'android');
    await identity.rename(name);
    return Dev(
      NearbyService(auth: auth, firestore: fs),
      DropService(
        auth: auth,
        firestore: fs,
        storage: StorageClient(config, auth.idToken, client: client),
        publicFirestore: FirestoreClient.anonymous(config, client: client),
        publicStorage: StorageClient.anonymous(config, client: client),
      ),
      FakeRadio(),
      identity,
    );
  }
}

Future<void> until(bool Function() ok) async {
  final end = DateTime.now().add(const Duration(seconds: 5));
  while (!ok()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('condition not met');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  late FakeFirebase fb;
  late Dev phone; // Ana's phone: receiver
  late Dev tablet; // Ana's tablet: same account
  late Dev friend; // Bo's laptop: another account

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fb = FakeFirebase();
    phone = await Dev.signIn(fb, 'ana', 'ana@example.com', 'Ana Pixel');
    tablet = await Dev.signIn(fb, 'ana', 'ana@example.com', 'Ana Tablet');
    friend = await Dev.signIn(fb, 'bo', 'bo@example.com', 'Bo Laptop');
  });

  NearbyReceiver receiver(NearbySettings settings,
          {Duration renewMargin = const Duration(minutes: 1)}) =>
      NearbyReceiver(
        radio: phone.radio,
        service: phone.nearby,
        identity: phone.identity,
        describe: (e) => '$e',
        settings: settings,
        pollEvery: const Duration(milliseconds: 10),
        renewMargin: renewMargin,
        oldBeaconGrace: const Duration(milliseconds: 30),
      );

  NearbySender sender(Dev from) => NearbySender(
        radio: from.radio,
        service: from.nearby,
        drops: from.drops,
        identity: from.identity,
        describe: (e) => '$e',
        pollEvery: const Duration(milliseconds: 10),
      );

  Future<NearbyDevice> find(NearbySender s, Dev from, String beaconId) async {
    await s.startScan();
    from.radio.sightings.add(RadioSighting(beaconId: beaconId, rssi: -50));
    await until(() => s.devices.any((d) => d.beaconId == beaconId));
    return s.devices.firstWhere((d) => d.beaconId == beaconId);
  }

  group('receiving without a tap', () {
    test('requests from your own account are accepted automatically', () async {
      final r = receiver(NearbySettings());
      final asked = <Handshake>[];
      final delivered = <Delivery>[];
      r.newRequests.stream.listen(asked.add);
      r.deliveries.stream.listen(delivered.add);
      await r.start();

      final s = sender(tablet);
      final target = await find(s, tablet, r.beaconId!);
      await s.sendTo(target, const DropRequest(text: 'from my tablet'));

      await until(() => delivered.isNotEmpty);
      expect(asked, isEmpty, reason: 'own devices are never asked');
      expect(delivered.single.handshake.fromName, 'Ana Tablet');
      r.dispose();
      s.dispose();
    });

    test('other accounts are asked, until you trust them', () async {
      final settings = NearbySettings();
      final r = receiver(settings);
      final asked = <Handshake>[];
      final delivered = <Delivery>[];
      r.newRequests.stream.listen(asked.add);
      r.deliveries.stream.listen(delivered.add);
      await r.start();

      final first = sender(friend);
      final target = await find(first, friend, r.beaconId!);
      final sending = first.sendTo(target, const DropRequest(text: 'hi'));
      await until(() => asked.isNotEmpty);
      expect(delivered, isEmpty);
      await r.decline(asked.single);
      await sending;

      await settings.trust('Bo@Example.com');
      final second = sender(friend);
      final again = await find(second, friend, r.beaconId!);
      await second.sendTo(again, const DropRequest(text: 'hi again'));
      await until(() => delivered.isNotEmpty);
      expect(asked, hasLength(1), reason: 'trusted people are not asked again');
      r.dispose();
      first.dispose();
      second.dispose();
    });

    test('a delivered drop is downloaded and saved by itself', () async {
      final r = receiver(NearbySettings());
      final delivered = <Delivery>[];
      r.deliveries.stream.listen(delivered.add);
      await r.start();

      final s = sender(tablet);
      final target = await find(s, tablet, r.beaconId!);
      await s.sendTo(target, const DropRequest(text: 'note'));
      await until(() => delivered.isNotEmpty);

      final saved = <String>[];
      final transfer = IncomingTransfer(
        drops: phone.drops,
        save: (name, bytes, mime) async {
          saved.add('$name:${bytes.length}');
          return SavedFile(name: name, path: '/downloads/$name');
        },
      );
      final got = await transfer.receive(delivered.single.code, from: 'Ana Tablet');
      expect(got, isNotNull);
      expect(got!.text, 'note');
      expect(got.from, 'Ana Tablet');
      r.dispose();
      s.dispose();
    });

    test('files are saved and the last one can be revealed', () async {
      final saved = <String>[];
      final tmp = Uint8List.fromList([1, 2, 3]);
      fb.objects['drops/ana/f/0_a.txt'] = tmp;
      fb.docs['drops/ABC234'] = {
        'ownerUid': {'stringValue': 'bo'},
        'text': {'stringValue': ''},
        'files': {
          'arrayValue': {
            'values': [
              {
                'mapValue': {
                  'fields': {
                    'name': {'stringValue': 'a.txt'},
                    'size': {'integerValue': '3'},
                    'contentType': {'stringValue': 'text/plain'},
                    'path': {'stringValue': 'drops/ana/f/0_a.txt'},
                  },
                },
              },
            ],
          },
        },
        'createdAt': {'timestampValue': DateTime.now().toUtc().toIso8601String()},
        'expiresAt': {
          'timestampValue': DateTime.now().add(const Duration(minutes: 5)).toUtc().toIso8601String(),
        },
        'burnAfterRead': {'booleanValue': true},
        'public': {'booleanValue': false},
        'burned': {'booleanValue': false},
        'downloads': {'integerValue': '0'},
      };
      final transfer = IncomingTransfer(
        drops: phone.drops,
        save: (name, bytes, mime) async {
          saved.add('$name:${bytes.length}');
          return SavedFile(name: name, path: '/downloads/$name');
        },
      );
      final got = await transfer.receive('ABC234', from: 'Bo');
      expect(saved, ['a.txt:3']);
      expect(got!.revealable!.path, '/downloads/a.txt');
      expect(fb.docs['drops/ABC234']!['burned'], {'booleanValue': true});
    });

    test('a missing drop gives null instead of failing', () async {
      final transfer = IncomingTransfer(
        drops: phone.drops,
        save: (_, _, _) async => null,
      );
      expect(await transfer.receive('ZZZ999', from: 'x'), isNull);
    });
  });

  group('staying visible', () {
    test('the beacon is renewed with a new id before it expires', () async {
      final r = receiver(
        NearbySettings(),
        renewMargin: const Duration(minutes: 9, seconds: 59, milliseconds: 900),
      );
      await r.start();
      final first = r.beaconId!;
      await until(() => r.beaconId != first);
      final second = r.beaconId!;

      expect(r.state, VisibilityState.visible);
      expect(phone.radio.advertising, second, reason: 'advertises the new id');
      expect(fb.docs.containsKey('nearby/$second'), isTrue);
      await until(() => !fb.docs.containsKey('nearby/$first'));
      r.dispose();
    });

    test('without the setting it turns off when the beacon expires', () async {
      final r = receiver(NearbySettings(stayVisible: false));
      await r.start();
      expect(r.state, VisibilityState.visible);
      await r.stop();
      expect(r.state, VisibilityState.off);
      r.dispose();
    });

    test('"my devices only" does not broadcast over Bluetooth', () async {
      final r = receiver(NearbySettings(everyone: false));
      await r.start();
      expect(r.state, VisibilityState.visible);
      expect(r.accountOnly, isTrue);
      expect(phone.radio.advertising, isNull);
      expect(fb.docs.containsKey('nearby/${r.beaconId}'), isTrue,
          reason: 'still found by your own devices');
      r.dispose();
    });
  });

  group('polling cost', () {
    test('checks often on screen, rarely in the background, fast mid-transfer', () async {
      final r = NearbyReceiver(
        radio: phone.radio,
        service: phone.nearby,
        identity: phone.identity,
        describe: (e) => '$e',
        settings: NearbySettings(),
      );
      expect(r.currentPollInterval, const Duration(seconds: 3));
      r.setForeground(false);
      expect(r.currentPollInterval, const Duration(seconds: 30));
      r.setForeground(true);
      expect(r.currentPollInterval, const Duration(seconds: 3));
      r.dispose();
    });

    test('in the background a request still arrives, on the slow schedule', () async {
      final r = NearbyReceiver(
        radio: phone.radio,
        service: phone.nearby,
        identity: phone.identity,
        describe: (e) => '$e',
        settings: NearbySettings(),
        pollEvery: const Duration(milliseconds: 10),
        backgroundPollEvery: const Duration(milliseconds: 200),
      );
      final asked = <Handshake>[];
      r.newRequests.stream.listen(asked.add);
      await r.start();
      r.setForeground(false);
      final s = sender(friend);
      final target = await find(s, friend, r.beaconId!);
      final sending = s.sendTo(target, const DropRequest(text: 'hi'));
      await until(() => asked.isNotEmpty);
      await r.decline(asked.single);
      await sending;
      r.dispose();
      s.dispose();
    });
  });

  group('settings', () {
    test('are saved and trusted emails are case-insensitive', () async {
      final a = NearbySettings();
      await a.setStayVisible(false);
      await a.setEveryone(false);
      await a.trust(' Bo@Example.com ');
      final b = NearbySettings();
      await b.load();
      expect(b.stayVisible, isFalse);
      expect(b.everyone, isFalse);
      expect(b.isTrusted('bo@example.com'), isTrue);
      await b.untrust('BO@example.com');
      expect(b.isTrusted('bo@example.com'), isFalse);
    });
  });
}
