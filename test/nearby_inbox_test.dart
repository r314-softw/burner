import 'dart:async';

import 'package:burner/l10n/app_localizations_en.dart';
import 'package:burner/nearby/handshake.dart';
import 'package:burner/nearby/incoming_transfer.dart';
import 'package:burner/nearby/nearby_controllers.dart';
import 'package:burner/nearby/nearby_inbox.dart';
import 'package:burner/nearby/nearby_radio.dart';
import 'package:burner/nearby/nearby_settings.dart';
import 'package:burner/notifications/app_notifier.dart';
import 'package:burner/notifications/background_host.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/saved_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_nearby_test.dart' show Dev, until;
import 'support/fake_firebase.dart';

class FakeNotifier implements AppNotifier {
  final shown = <AppNotification>[];
  final cancelled = <String>[];
  final _events = StreamController<NotificationEvent>.broadcast();
  bool permissionAsked = false;

  void press(AppNotification n, [String button = '']) => _events.add(
        NotificationEvent(id: n.id, buttonId: button, payload: n.payload),
      );

  @override
  Stream<NotificationEvent> get events => _events.stream;

  @override
  Future<bool> requestPermission() async => permissionAsked = true;

  @override
  Future<void> show(AppNotification n) async => shown.add(n);

  @override
  Future<void> cancel(String id) async => cancelled.add(id);

  @override
  Future<void> dispose() async {}
}

class FakeBackground implements BackgroundHost {
  final calls = <String>[];

  @override
  Future<void> start({required String title, required String text}) async =>
      calls.add('start:$title|$text');

  @override
  Future<void> stop() async => calls.add('stop');
}

void main() {
  late FakeFirebase fb;
  late Dev phone;
  late Dev friend;
  late NearbySettings settings;
  late NearbyReceiver receiver;
  late FakeNotifier notifier;
  late FakeBackground background;
  late NearbyInbox inbox;
  var foreground = false;
  var answer = RequestAnswer.accept;
  final shownRequests = <Handshake>[];
  final received = <ReceivedTransfer>[];
  final windowShown = <int>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    foreground = false;
    answer = RequestAnswer.accept;
    shownRequests.clear();
    received.clear();
    windowShown.clear();
    fb = FakeFirebase();
    phone = await Dev.signIn(fb, 'ana', 'ana@example.com', 'Ana Pixel');
    friend = await Dev.signIn(fb, 'bo', 'bo@example.com', 'Bo Laptop');
    settings = NearbySettings();
    notifier = FakeNotifier();
    background = FakeBackground();
    receiver = NearbyReceiver(
      radio: phone.radio,
      service: phone.nearby,
      identity: phone.identity,
      describe: (e) => '$e',
      settings: settings,
      pollEvery: const Duration(milliseconds: 10),
    );
    inbox = NearbyInbox(
      receiver: receiver,
      settings: settings,
      notifier: notifier,
      background: background,
      drops: phone.drops,
      save: (name, bytes, mime) async => SavedFile(name: name, path: '/dl/$name'),
      l10n: AppLocalizationsEn.new,
      inForeground: () => foreground,
      showWindow: () async => windowShown.add(1),
      ask: (h) async {
        shownRequests.add(h);
        return answer;
      },
      onReceived: received.add,
    )..start();
  });

  tearDown(() async {
    await inbox.dispose();
    receiver.dispose();
  });

  NearbySender sender() => NearbySender(
        radio: friend.radio,
        service: friend.nearby,
        drops: friend.drops,
        identity: friend.identity,
        describe: (e) => '$e',
        pollEvery: const Duration(milliseconds: 10),
      );

  /// Starts sending and returns a handle that completes when it is over.
  Future<Completer<void>> send(NearbySender s, DropRequest request) async {
    await s.startScan();
    friend.radio.sightings.add(RadioSighting(beaconId: receiver.beaconId!, rssi: -50));
    await until(() => s.devices.isNotEmpty);
    final done = Completer<void>();
    s.sendTo(s.devices.single, request).whenComplete(done.complete);
    return done;
  }

  test('being visible starts the background service and stops it again', () async {
    await receiver.start();
    expect(background.calls.single, startsWith('start:Burner is visible nearby'));
    expect(background.calls.single, contains('Ana Pixel'));
    expect(notifier.permissionAsked, isTrue);
    await receiver.stop();
    expect(background.calls.last, 'stop');
  });

  test('with the app closed a request becomes a notification you can answer', () async {
    await receiver.start();
    final s = sender();
    final sending = await send(s, const DropRequest(text: 'hi'));
    await until(() => notifier.shown.isNotEmpty);

    final n = notifier.shown.single;
    expect(n.title, contains('Bo Laptop'));
    expect(n.buttons.map((b) => b.id), ['accept', 'trust', 'decline']);
    expect(shownRequests, isEmpty, reason: 'no dialog while closed');

    notifier.press(n, 'accept');
    await sending.future;
    expect(s.stage, SendStage.delivered);
    s.dispose();
  });

  test('declining from the notification declines the request', () async {
    await receiver.start();
    final s = sender();
    final sending = await send(s, const DropRequest(text: 'hi'));
    await until(() => notifier.shown.isNotEmpty);
    notifier.press(notifier.shown.single, 'decline');
    await sending.future;
    expect(s.stage, SendStage.declined);
    s.dispose();
  });

  test('"always accept" trusts the sender for next time', () async {
    await receiver.start();
    final s = sender();
    final sending = await send(s, const DropRequest(text: 'hi'));
    await until(() => notifier.shown.isNotEmpty);
    notifier.press(notifier.shown.single, 'trust');
    await sending.future;
    expect(settings.isTrusted('bo@example.com'), isTrue);
    s.dispose();
  });

  test('with the app open the request shows the dialog instead', () async {
    foreground = true;
    answer = RequestAnswer.decline;
    await receiver.start();
    final s = sender();
    final sending = await send(s, const DropRequest(text: 'hi'));
    await sending.future;
    expect(shownRequests.single.fromName, 'Bo Laptop');
    expect(notifier.shown, isEmpty);
    expect(s.stage, SendStage.declined);
    s.dispose();
  });

  test('a trusted delivery is saved, and announced when the app is closed', () async {
    await settings.trust('bo@example.com');
    await receiver.start();
    final s = sender();
    final sending = await send(s, const DropRequest(text: 'a note'));
    await sending.future;
    await until(() => notifier.shown.isNotEmpty);

    final n = notifier.shown.single;
    expect(n.title, 'Received from Bo Laptop');
    expect(n.body, 'A text note');
    expect(received, isEmpty, reason: 'announced by notification, not the UI');
    s.dispose();
  });

  test('with the app open a delivery goes straight to the UI', () async {
    foreground = true;
    await settings.trust('bo@example.com');
    await receiver.start();
    final s = sender();
    await (await send(s, const DropRequest(text: 'a note'))).future;
    await until(() => received.isNotEmpty);
    expect(received.single.text, 'a note');
    expect(notifier.shown, isEmpty);
    s.dispose();
  });
}
