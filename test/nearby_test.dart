import 'dart:async';
import 'dart:math';

import 'package:burner/config/firebase_config.dart';
import 'package:burner/nearby/beacon.dart';
import 'package:burner/nearby/device_identity.dart';
import 'package:burner/nearby/handshake.dart';
import 'package:burner/nearby/nearby_controllers.dart';
import 'package:burner/nearby/nearby_radio.dart';
import 'package:burner/nearby/nearby_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';
import 'support/fakes.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

/// One signed-in device talking to the shared [FakeFirebase].
class Device {
  Device._(this.auth, this.nearby, this.drops, this.radio, this.identity);

  final AuthService auth;
  final NearbyService nearby;
  final DropService drops;
  final FakeRadio radio;
  final DeviceIdentity identity;

  static Future<Device> signIn(FakeFirebase fb, String uid, String email, String name,
      {FakeRadio? radio}) async {
    final client = fb.clientFor(uid, email);
    final auth = AuthService(config, client: client);
    await auth.signIn(email, 'secret1');
    final fs = FirestoreClient(config, auth.idToken, client: client);
    final drops = DropService(
      auth: auth,
      firestore: fs,
      storage: StorageClient(config, auth.idToken, client: client),
      publicFirestore: FirestoreClient.anonymous(config, client: client),
      publicStorage: StorageClient.anonymous(config, client: client),
    );
    final identity = DeviceIdentity(platform: 'linux');
    await identity.rename(name);
    return Device._(auth, NearbyService(auth: auth, firestore: fs), drops, radio ?? FakeRadio(), identity);
  }
}

Future<void> until(bool Function() condition, {Duration timeout = const Duration(seconds: 5)}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('condition not met');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

String describe(Object e) => '$e';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('BeaconPayload', () {
    test('round-trips an id through the advertisement bytes', () {
      final id = BeaconPayload.newId(Random(3));
      expect(BeaconPayload.idPattern.hasMatch(id), isTrue);
      final bytes = BeaconPayload.encode(id);
      expect(bytes.length, 15, reason: 'must fit a legacy 31-byte advertisement');
      expect(bytes.sublist(0, 3), [0x42, 0x52, 0x01]);
      expect(BeaconPayload.decode(bytes), id);
    });

    test('ignores other manufacturers\' data', () {
      expect(BeaconPayload.decode([1, 2, 3]), isNull);
      expect(BeaconPayload.decode(List.filled(15, 0)), isNull);
      expect(() => BeaconPayload.encode('nothex'), throwsArgumentError);
    });
  });

  group('Handshake', () {
    test('verification code is 4 digits and stable for the same request', () {
      final a = Handshake.verificationCodeFor('ab' * 12, '0123456789abcdef');
      expect(a, matches(RegExp(r'^\d{4}$')));
      expect(Handshake.verificationCodeFor('ab' * 12, '0123456789abcdef'), a);
      expect(Handshake.verificationCodeFor('ab' * 12, 'fedcba9876543210'), isNot(a));
    });

    test('device names are trimmed and capped', () {
      expect(NearbyService.cleanDeviceName('  Ana   Pixel '), 'Ana Pixel');
      expect(NearbyService.cleanDeviceName(''), 'Peteca device');
      expect(NearbyService.cleanDeviceName('x' * 60).length, NearbyLimits.maxDeviceName);
    });
  });

  group('Nearby end to end', () {
    late FakeFirebase fb;
    late Device phone; // receiver
    late Device laptop; // sender

    setUp(() async {
      fb = FakeFirebase();
      phone = await Device.signIn(fb, 'uidPhone', 'ana@example.com', 'Ana Pixel');
      laptop = await Device.signIn(fb, 'uidLaptop', 'bo@example.com', 'Bo Ubuntu');
    });

    NearbyReceiver receiver() => NearbyReceiver(
          radio: phone.radio,
          service: phone.nearby,
          identity: phone.identity,
          describe: describe,
          pollEvery: const Duration(milliseconds: 10),
        );

    NearbySender sender() => NearbySender(
          radio: laptop.radio,
          service: laptop.nearby,
          drops: laptop.drops,
          identity: laptop.identity,
          describe: describe,
          pollEvery: const Duration(milliseconds: 10),
        );

    test('visible device is advertised and registered with its verified email', () async {
      final r = receiver();
      await r.start();
      expect(r.state, VisibilityState.visible);
      final id = r.beaconId!;
      expect(phone.radio.advertising, id);
      final doc = fb.docs['nearby/$id']!;
      expect(doc['ownerEmail'], {'stringValue': 'ana@example.com'});
      expect(doc['deviceName'], {'stringValue': 'Ana Pixel'});

      await r.stop();
      expect(phone.radio.advertising, isNull);
      expect(fb.docs.containsKey('nearby/$id'), isFalse, reason: 'beacon withdrawn');
      r.dispose();
    });

    test('scan → request → matching codes → accept → upload → delivered', () async {
      final r = receiver();
      final requests = <Handshake>[];
      final delivered = <String>[];
      r.newRequests.stream.listen(requests.add);
      r.deliveries.stream.listen((d) => delivered.add(d.code));
      await r.start();

      final s = sender();
      await s.startScan();
      expect(s.stage, SendStage.scanning);
      laptop.radio.sightings.add(RadioSighting(beaconId: r.beaconId!, rssi: -55));
      await until(() => s.devices.isNotEmpty);
      final device = s.devices.single;
      expect(device.deviceName, 'Ana Pixel');
      expect(device.ownerEmail, 'ana@example.com');
      expect(device.proximity, Proximity.veryClose);
      expect(device.sameAccount, isFalse);

      final sending = s.sendTo(device, const DropRequest(text: 'hello from the laptop'));
      await until(() => requests.isNotEmpty);
      final incoming = requests.single;
      expect(incoming.fromName, 'Bo Ubuntu');
      expect(incoming.fromEmail, 'bo@example.com');
      expect(incoming.verificationCode, s.handshake!.verificationCode,
          reason: 'both screens must show the same check code');

      await r.accept(incoming);
      await sending;
      expect(s.stage, SendStage.delivered);

      await until(() => delivered.isNotEmpty);
      final code = delivered.single;
      final drop = await phone.drops.find(code);
      expect(drop, isNotNull);
      expect(drop!.text, 'hello from the laptop');
      expect(drop.burnAfterRead, isTrue);
      expect(drop.expiresAt.difference(DateTime.now()).inMinutes,
          lessThanOrEqualTo(NearbyLimits.dropTtl.inMinutes));

      r.dispose();
      s.dispose();
    });

    test('declined request uploads nothing', () async {
      final r = receiver();
      final requests = <Handshake>[];
      r.newRequests.stream.listen(requests.add);
      await r.start();

      final s = sender();
      await s.startScan();
      laptop.radio.sightings.add(RadioSighting(beaconId: r.beaconId!, rssi: -80));
      await until(() => s.devices.isNotEmpty);
      final sending = s.sendTo(s.devices.single, const DropRequest(text: 'nope'));
      await until(() => requests.isNotEmpty);
      await r.decline(requests.single);
      await sending;

      expect(s.stage, SendStage.declined);
      expect(fb.docs.keys.where((k) => k.startsWith('drops/')), isEmpty);
      r.dispose();
      s.dispose();
    });

    test('unknown beacons are ignored and own beacon is skipped', () async {
      final r = receiver();
      await r.start();
      final s = NearbySender(
        radio: laptop.radio,
        service: laptop.nearby,
        drops: laptop.drops,
        identity: laptop.identity,
        describe: describe,
        ownBeaconIds: () => r.ownBeaconIds,
      );
      await s.startScan();
      laptop.radio.sightings
        ..add(RadioSighting(beaconId: BeaconPayload.newId(), rssi: -40))
        ..add(RadioSighting(beaconId: r.beaconId!, rssi: -40));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(s.devices, isEmpty);
      r.dispose();
      s.dispose();
    });

    test('Bluetooth off is reported but your own devices are still listed', () async {
      laptop.radio.status = RadioStatus.off;
      final s = sender();
      await s.startScan();
      expect(s.radioStatus, RadioStatus.off);
      expect(s.stage, SendStage.scanning);
      await s.turnOnBluetooth();
      expect(s.radioStatus, RadioStatus.ready);
      s.dispose();
    });

    test('own devices find each other without Bluetooth (web) and can send', () async {
      // Bo's browser tab: no Bluetooth at all.
      final browser = await Device.signIn(fb, 'uidLaptop', 'bo@example.com', 'Bo Chrome',
          radio: FakeRadio(canAdvertise: false, canScan: false, status: RadioStatus.unsupported));
      final r = NearbyReceiver(
        radio: browser.radio,
        service: browser.nearby,
        identity: browser.identity,
        describe: describe,
        pollEvery: const Duration(milliseconds: 10),
      );
      final requests = <Handshake>[];
      final delivered = <String>[];
      r.newRequests.stream.listen(requests.add);
      r.deliveries.stream.listen((d) => delivered.add(d.code));
      await r.start();
      expect(r.state, VisibilityState.visible);
      expect(r.accountOnly, isTrue);
      expect(browser.radio.advertising, isNull, reason: 'browsers cannot advertise');

      // Bo's laptop (same account) lists it with no Bluetooth sighting.
      final s = NearbySender(
        radio: FakeRadio(canScan: false),
        service: laptop.nearby,
        drops: laptop.drops,
        identity: laptop.identity,
        describe: describe,
        pollEvery: const Duration(milliseconds: 10),
        accountPollEvery: const Duration(milliseconds: 20),
      );
      await s.startScan();
      await until(() => s.devices.isNotEmpty);
      final d = s.devices.single;
      expect(d.deviceName, 'Bo Chrome');
      expect(d.sameAccount, isTrue);
      expect(d.proximity, Proximity.yourDevice);

      final sending = s.sendTo(d, const DropRequest(text: 'to my browser'));
      await sending; // your own devices accept without asking
      expect(requests, isEmpty);
      expect(s.stage, SendStage.delivered);
      await until(() => delivered.isNotEmpty);
      r.dispose();
      s.dispose();
    });

    test('other accounts are not listed without Bluetooth', () async {
      final r = receiver();
      await r.start(); // Ana's phone
      final s = NearbySender(
        radio: FakeRadio(canScan: false),
        service: laptop.nearby, // Bo
        drops: laptop.drops,
        identity: laptop.identity,
        describe: describe,
        accountPollEvery: const Duration(milliseconds: 20),
      );
      await s.startScan();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(s.devices, isEmpty);
      r.dispose();
      s.dispose();
    });

    test('web Bluetooth chooser adds the picked device', () async {
      final r = receiver();
      await r.start();
      final webRadio = FakeRadio(canScan: false, canPick: true)
        ..picked = RadioSighting(beaconId: r.beaconId!, rssi: -60);
      final s = NearbySender(
        radio: webRadio,
        service: laptop.nearby,
        drops: laptop.drops,
        identity: laptop.identity,
        describe: describe,
      );
      await s.startScan();
      expect(s.canPick, isTrue);
      await s.pickWithBluetooth();
      expect(s.devices.single.deviceName, 'Ana Pixel');
      r.dispose();
      s.dispose();
    });

    test('a device with several live beacons is listed once', () async {
      // Bo's PC left beacons behind (renewals, a crash): same name, platform.
      final pc = await Device.signIn(fb, 'uidLaptop', 'bo@example.com', 'Bo PC');
      for (var i = 0; i < 3; i++) {
        await pc.nearby.publishBeacon(
          beaconId: BeaconPayload.newId(),
          deviceName: 'Bo PC',
          platform: 'linux',
        );
      }
      final s = NearbySender(
        radio: FakeRadio(canScan: false),
        service: laptop.nearby,
        drops: laptop.drops,
        identity: laptop.identity,
        describe: describe,
        accountPollEvery: const Duration(milliseconds: 20),
      );
      await s.startScan();
      await until(() => s.devices.isNotEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(s.devices.map((d) => d.deviceName), ['Bo PC']);
      s.dispose();
    });

    test('two devices with the same name are both listed', () async {
      for (final id in ['AAAAAAAAAAAAAAAAAAAA', 'BBBBBBBBBBBBBBBBBBBB']) {
        await laptop.nearby.publishBeacon(
          beaconId: BeaconPayload.newId(),
          deviceName: 'Ubuntu computer',
          platform: 'linux',
          deviceId: id,
        );
      }
      final pc = await Device.signIn(fb, 'uidLaptop', 'bo@example.com', 'Bo PC');
      final s = NearbySender(
        radio: FakeRadio(canScan: false),
        service: pc.nearby,
        drops: pc.drops,
        identity: pc.identity,
        describe: describe,
        accountPollEvery: const Duration(milliseconds: 20),
      );
      await s.startScan();
      await until(() => s.devices.length == 2);
      s.dispose();
    });

    test('a visible device names its install in the beacon', () async {
      final r = receiver();
      await r.start();
      final doc = fb.docs['nearby/${r.beaconId}']!;
      expect(doc['deviceId'], {'stringValue': phone.identity.installId});
      expect(phone.identity.installId, matches(RegExp(r'^[A-Za-z0-9]{20}$')));
      r.dispose();
    });

    test('beacons left by a run that never stopped are withdrawn on start', () async {
      SharedPreferences.setMockInitialValues({});
      final first = receiver();
      await first.start();
      final left = first.beaconId!;
      // The app was killed: no stop(), the beacon is still there.
      expect(fb.docs['nearby/$left'], isNotNull);

      final again = receiver();
      await again.start();
      expect(fb.docs['nearby/$left'], isNull);
      expect(fb.docs['nearby/${again.beaconId}'], isNotNull);
      again.dispose();
    });

    test('visibility falls back to your own devices if advertising fails', () async {
      phone.radio.failAdvertising = true;
      final r = receiver();
      await r.start();
      expect(r.state, VisibilityState.visible);
      expect(r.accountOnly, isTrue);
      expect(r.error, isNotNull);
      r.dispose();
    });
  });
}
