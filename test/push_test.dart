import 'dart:async';

import 'package:burner/l10n/app_localizations_en.dart';
import 'package:burner/nearby/beacon.dart';
import 'package:burner/nearby/handshake.dart';
import 'package:burner/nearby/nearby_controllers.dart';
import 'package:burner/nearby/nearby_inbox.dart';
import 'package:burner/nearby/nearby_settings.dart';
import 'package:burner/push/push_channel.dart';
import 'package:burner/push/push_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/saved_file.dart';
import 'package:burner/util/file_kind.dart';
import 'package:cross_file/cross_file.dart';
import 'package:burner/services/drop_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_nearby_test.dart' show Dev, config, until;
import 'nearby_inbox_test.dart' show FakeNotifier, FakeBackground;
import 'support/fake_firebase.dart';

class FakePush implements PushChannel {
  String? current = 'token-1';
  final tokenStream = StreamController<String>.broadcast();
  final requestStream = StreamController<PushRequest>.broadcast();
  PushRequest? initial;

  @override
  Future<String?> token() async => current;

  @override
  Stream<String> get tokens => tokenStream.stream;

  @override
  Stream<PushRequest> get requests => requestStream.stream;

  @override
  Future<PushRequest?> takeInitial() async {
    final p = initial;
    initial = null;
    return p;
  }
}

void main() {
  late FakeFirebase fb;
  late Dev phone;
  late Dev friend;
  late NearbyReceiver receiver;
  late FakeNotifier notifier;
  late FakePush push;
  late NearbyInbox inbox;
  late NearbySettings settings;
  var foreground = false;
  final asked = <Handshake>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    foreground = false;
    asked.clear();
    fb = FakeFirebase();
    phone = await Dev.signIn(fb, 'ana', 'ana@example.com', 'Ana Pixel');
    friend = await Dev.signIn(fb, 'bo', 'bo@example.com', 'Bo Laptop');
    notifier = FakeNotifier();
    push = FakePush();
    settings = NearbySettings();
    receiver = NearbyReceiver(
      radio: phone.radio,
      service: phone.nearby,
      identity: phone.identity,
      describe: (e) => '$e',
      settings: settings,
      pollEvery: const Duration(milliseconds: 10),
    );
  });

  String? status(Handshake h) =>
      fb.docs['handshakes/${h.id}']?['status']?['stringValue'] as String?;

  void startInbox() {
    inbox = NearbyInbox(
      receiver: receiver,
      settings: settings,
      notifier: notifier,
      background: FakeBackground(),
      drops: phone.drops,
      save: (name, bytes, mime) async =>
          SavedFile(name: name, path: '/dl/$name'),
      l10n: AppLocalizationsEn.new,
      inForeground: () => foreground,
      showWindow: () async {},
      ask: (h) async {
        asked.add(h);
        return RequestAnswer.decline;
      },
      onReceived: (_) {},
      pushes: push.requests,
      initialPush: push.takeInitial,
    )..start();
  }

  tearDown(() async {
    await inbox.dispose();
    receiver.dispose();
  });

  /// Bo sends a request to a beacon of Ana's phone, without Ana's receiver
  /// polling for it: only the push can bring it.
  Future<Handshake> requestFromBo({List<RequestFile> files = const []}) async {
    final beaconId = BeaconPayload.newId();
    await phone.nearby.publishBeacon(
      beaconId: beaconId,
      deviceName: 'Ana Pixel',
      platform: 'android',
    );
    final device = (await friend.nearby.lookup(beaconId))!;
    return friend.nearby.request(
      device: device,
      fromName: 'Bo Laptop',
      fileCount: files.length,
      totalBytes: files.fold(0, (sum, f) => sum + f.size),
      hasText: true,
      files: files,
    );
  }

  test(
    'a pushed request pops up an urgent notification with the files',
    () async {
      startInbox();
      final h = await requestFromBo(
        files: const [
          RequestFile(name: 'beach.jpg', type: 'image/jpeg', size: 2048),
          RequestFile(name: 'notes.pdf', type: 'application/pdf', size: 10),
        ],
      );
      push.requestStream.add(PushRequest(h.id));
      await until(() => notifier.shown.isNotEmpty);

      final n = notifier.shown.single;
      expect(n.urgent, isTrue);
      expect(n.title, contains('Bo Laptop'));
      expect(n.body, contains(h.verificationCode));
      expect(n.lines, [
        '🖼️ beach.jpg · 2.0 KB',
        '📕 notes.pdf · 10 B',
        '📝 a text note',
      ]);
      expect(n.timeout, isNotNull);
    },
  );

  test('push and polling bring the same request only once', () async {
    startInbox();
    final h = await requestFromBo();
    push.requestStream.add(PushRequest(h.id));
    push.requestStream.add(PushRequest(h.id));
    await until(() => notifier.shown.isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(notifier.shown, hasLength(1));
  });

  test('accepting from the push notification waits for the delivery', () async {
    startInbox();
    final h = await requestFromBo();
    final delivered = <Delivery>[];
    receiver.deliveries.stream.listen(delivered.add);
    push.requestStream.add(PushRequest(h.id));
    await until(() => notifier.shown.isNotEmpty);
    notifier.press(notifier.shown.single, 'accept');

    await until(() => status(h) == 'accepted');
    await friend.nearby.deliver(h, 'ABC234');
    await until(() => delivered.isNotEmpty);
    expect(delivered.single.code, 'ABC234');
    expect(
      receiver.state,
      VisibilityState.off,
      reason: 'push works without being visible',
    );
  });

  test('a button on the native notification answers after launch', () async {
    final h = await requestFromBo();
    push.initial = PushRequest(h.id, button: 'decline');
    startInbox();
    await until(() => status(h) == 'declined');
    expect(notifier.shown, isEmpty);
  });

  test('with the app in front a pushed request opens the dialog', () async {
    foreground = true;
    startInbox();
    final h = await requestFromBo(
      files: const [
        RequestFile(name: 'a.zip', type: 'application/zip', size: 1),
      ],
    );
    push.requestStream.add(PushRequest(h.id));
    await until(() => asked.isNotEmpty);
    expect(asked.single.files.single.name, 'a.zip');
  });

  test('pushes for unknown or finished requests are ignored', () async {
    startInbox();
    final h = await requestFromBo();
    await friend.nearby.cancel(h);
    push.requestStream.add(PushRequest(h.id));
    push.requestStream.add(const PushRequest('nope'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(notifier.shown, isEmpty);
  });

  test('a trusted sender is accepted from the push without asking', () async {
    await settings.trust('bo@example.com');
    startInbox();
    final h = await requestFromBo();
    push.requestStream.add(PushRequest(h.id));
    await until(() => status(h) == 'accepted');
    expect(notifier.shown, isEmpty);
  });

  group('PushService', () {
    late PushService service;

    setUp(() async {
      startInbox();
      final client = fb.clientFor('ana', 'ana@example.com');
      final auth = AuthService(config, client: client);
      await auth.signIn('ana@example.com', 'secret1');
      service = PushService(
        auth: auth,
        firestore: FirestoreClient(config, auth.idToken, client: client),
        channel: push,
      );
    });

    test(
      'stores the token under a device id the beacon then carries',
      () async {
        expect(service.deviceId, isNull);
        await service.register();
        final id = service.deviceId!;
        expect(id, matches(RegExp(r'^[A-Za-z0-9]{20}$')));
        final doc = fb.docs['pushTokens/$id']!;
        expect(doc['ownerUid'], {'stringValue': 'ana'});
        expect(doc['token'], {'stringValue': 'token-1'});

        final r = NearbyReceiver(
          radio: phone.radio,
          service: phone.nearby,
          identity: phone.identity,
          describe: (e) => '$e',
          pushDeviceId: () => service.deviceId,
        );
        await r.start();
        expect(fb.docs['nearby/${r.beaconId}']!['deviceId'], {
          'stringValue': id,
        });
        await r.stop();
        r.dispose();
      },
    );

    test('a new token replaces the old one; signing out removes it', () async {
      await service.register();
      final id = service.deviceId!;
      push.tokenStream.add('token-2');
      await until(
        () => fb.docs['pushTokens/$id']?['token']?['stringValue'] == 'token-2',
      );
      await service.unregister();
      expect(fb.docs.containsKey('pushTokens/$id'), isFalse);
      expect(service.deviceId, isNull);
    });

    test('no push on this device: nothing is stored', () async {
      push.current = null;
      await service.register();
      expect(service.deviceId, isNull);
      expect(fb.docs.keys.where((k) => k.startsWith('pushTokens/')), isEmpty);
    });
  });

  test('requests carry each file\'s name, type and size', () async {
    startInbox();
    final s = NearbySender(
      radio: friend.radio,
      service: friend.nearby,
      drops: friend.drops,
      identity: friend.identity,
      describe: (e) => '$e',
      pollEvery: const Duration(milliseconds: 10),
    );
    await receiver.start();
    await s.startScan();
    final file = XFile.fromData(
      Uint8List.fromList([1, 2, 3]),
      name: 'clip.mp4',
      path: 'clip.mp4',
      mimeType: 'video/mp4',
    );
    unawaited(
      s.sendTo(
        (await friend.nearby.lookup(receiver.beaconId!))!,
        DropRequest(files: [file]),
      ),
    );
    await until(() => s.handshake != null);
    final stored = (await phone.nearby.fetch(s.handshake!.id))!;
    expect(stored.files.single.name, 'clip.mp4');
    expect(stored.files.single.type, 'video/mp4');
    expect(stored.files.single.size, 3);
    expect(FileKind.of('clip.mp4', 'video/mp4'), FileKind.video);
    await s.cancel();
    s.dispose();
  });
}
