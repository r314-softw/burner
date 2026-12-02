import 'dart:async';

import '../l10n/app_localizations.dart';
import '../notifications/app_notifier.dart';
import '../notifications/background_host.dart';
import '../push/push_channel.dart';
import '../services/drop_service.dart';
import '../services/file_revealer.dart';
import '../util/file_kind.dart';
import '../util/format.dart';
import 'handshake.dart';
import 'incoming_transfer.dart';
import 'nearby_controllers.dart';
import 'nearby_settings.dart';

/// The user's answer to an incoming request.
enum RequestAnswer { accept, acceptAndTrust, decline }

/// "2 files (3.1 MB) and a text note", localized.
String requestSummary(AppLocalizations l, Handshake h) {
  final what = [
    if (h.fileCount > 0) l.filesWithSize(h.fileCount, formatBytes(h.totalBytes)),
    if (h.hasText) l.aTextNote,
  ];
  return what.length == 2 ? l.joinAnd(what[0], what[1]) : what.join();
}

/// One line per file ("🖼️ photo.jpg · 2.1 MB"), at most [max], then
/// "and N more files"; plus the text note. For notifications.
List<String> requestLines(AppLocalizations l, Handshake h, {int max = 5}) => [
      for (final f in h.files.take(max))
        '${FileKind.of(f.name, f.type).emoji} ${f.name} · ${formatBytes(f.size)}',
      if (h.files.length > max) l.andMoreFiles(h.files.length - max),
      if (h.hasText) '${FileKind.text.emoji} ${l.aTextNote}',
    ];

/// Everything that happens to Nearby transfers around the window: requests
/// and deliveries are handled (and announced with notifications) whether the
/// window is open, hidden in the top bar, or the Android app is closed.
///
/// - Requests from your own devices and trusted people never ask; the
///   [NearbyReceiver] accepts them itself.
/// - Other requests open a dialog when the app is in front, or a notification
///   with Accept / Decline / Always accept when it isn't.
/// - Delivered drops are downloaded and saved right away, then announced.
/// - On Android a foreground service keeps all of this alive while visible.
class NearbyInbox {
  NearbyInbox({
    required this.receiver,
    required this.settings,
    required this.notifier,
    required this.background,
    required this.drops,
    required this.save,
    required this.l10n,
    required this.inForeground,
    required this.showWindow,
    required this.ask,
    required this.onReceived,
    this.pushes = const Stream.empty(),
    this.initialPush,
  });

  final NearbyReceiver receiver;
  final NearbySettings settings;
  final AppNotifier notifier;
  final BackgroundHost background;
  final DropService drops;
  final FileSink save;
  final AppLocalizations Function() l10n;

  /// True when the app is open in front of the user.
  final bool Function() inForeground;
  final Future<void> Function() showWindow;

  /// Shows the request dialog.
  final Future<RequestAnswer?> Function(Handshake h) ask;

  /// A transfer arrived while the app is in front (show it, open the folder).
  final void Function(ReceivedTransfer transfer) onReceived;

  /// Requests pushed by FCM (Android), the second way in next to polling.
  final Stream<PushRequest> pushes;

  /// The push notification that launched the app, if any.
  final Future<PushRequest?> Function()? initialPush;

  final _subs = <StreamSubscription<Object>>[];
  final _requests = <String, Handshake>{};
  final _received = <String, ReceivedTransfer>{};
  bool _backgroundOn = false;
  bool _asked = false;
  int _counter = 0;

  void start() {
    _subs
      ..add(receiver.newRequests.stream.listen(_onRequest))
      ..add(receiver.deliveries.stream.listen(_onDelivery))
      ..add(notifier.events.listen(_onEvent))
      ..add(pushes.listen(_onPush));
    receiver.addListener(_syncBackground);
    _syncBackground();
    initialPush?.call().then((p) => p == null ? null : _onPush(p));
  }

  Future<void> dispose() async {
    receiver.removeListener(_syncBackground);
    for (final sub in _subs) {
      await sub.cancel();
    }
    if (_backgroundOn) await background.stop();
  }

  // ---- Requests -----------------------------------------------------------

  /// A request that came by push. Whichever of push and polling brings it
  /// first shows it; the receiver drops the second.
  Future<void> _onPush(PushRequest p) async {
    final h = await receiver.claimPushed(p.handshakeId, force: p.button.isNotEmpty);
    if (h == null) return;
    await notifier.cancel('request-${h.id}');
    return switch (p.button) {
      'accept' => _apply(h, RequestAnswer.accept),
      'trust' => _apply(h, RequestAnswer.acceptAndTrust),
      'decline' => _apply(h, RequestAnswer.decline),
      _ => _onRequest(h),
    };
  }

  Future<void> _onRequest(Handshake h) async {
    if (inForeground()) return _askAndApply(h);
    _requests[h.id] = h;
    final l = l10n();
    final left = h.expiresAt.difference(DateTime.now());
    await notifier.show(AppNotification(
      id: 'request-${h.id}',
      title: l.wantsToSend(h.fromName, requestSummary(l, h)),
      body: l.notifCheckCode(h.verificationCode),
      lines: requestLines(l, h),
      urgent: true,
      timeout: left.isNegative ? Duration.zero : left,
      payload: h.id,
      buttons: [
        NotificationButton('accept', l.accept),
        NotificationButton('trust', l.acceptAlways(h.fromName)),
        NotificationButton('decline', l.decline),
      ],
    ));
  }

  Future<void> _askAndApply(Handshake h) async {
    await showWindow();
    await _apply(h, await ask(h));
  }

  Future<void> _apply(Handshake h, RequestAnswer? answer) async {
    switch (answer) {
      case RequestAnswer.accept:
        await receiver.accept(h);
      case RequestAnswer.acceptAndTrust:
        await settings.trust(h.fromEmail);
        await receiver.accept(h);
      case RequestAnswer.decline:
        await receiver.decline(h);
      case null:
        break;
    }
  }

  // ---- Deliveries ---------------------------------------------------------

  Future<void> _onDelivery(Delivery d) async {
    final transfer = await IncomingTransfer(drops: drops, save: save)
        .receive(d.code, from: d.handshake.fromName);
    if (transfer == null) return;
    if (inForeground()) {
      onReceived(transfer);
      return;
    }
    final l = l10n();
    final id = 'received-${_counter++}';
    _received[id] = transfer;
    await notifier.show(AppNotification(
      id: id,
      title: l.notifReceivedTitle(transfer.from),
      body: _receivedBody(l, transfer),
      payload: id,
      buttons: [
        if (transfer.revealable != null)
          NotificationButton('folder', l.showInFolder),
      ],
    ));
  }

  String _receivedBody(AppLocalizations l, ReceivedTransfer t) => [
        if (t.files.isNotEmpty) l.notifReceivedFiles(t.files.length),
        if (t.hasText) l.notifReceivedText,
        if (t.failed > 0) l.notifReceivedFailed(t.failed),
      ].join(' · ');

  // ---- Notification taps and buttons --------------------------------------

  Future<void> _onEvent(NotificationEvent e) async {
    if (e.id.startsWith('request-')) {
      final h = _requests.remove(e.payload);
      if (h == null) return showWindow();
      return switch (e.buttonId) {
        'accept' => _apply(h, RequestAnswer.accept),
        'trust' => _apply(h, RequestAnswer.acceptAndTrust),
        'decline' => _apply(h, RequestAnswer.decline),
        _ => _askAndApply(h),
      };
    }
    if (e.id.startsWith('received-')) {
      final t = _received.remove(e.payload);
      if (t == null) return showWindow();
      final file = t.revealable;
      if (e.buttonId == 'folder' && file != null) {
        await revealSavedFile(file);
      } else {
        await showWindow();
        onReceived(t);
      }
    }
  }

  // ---- Background service -------------------------------------------------

  void _syncBackground() {
    final visible = receiver.state == VisibilityState.visible;
    if (visible == _backgroundOn) return;
    _backgroundOn = visible;
    if (!visible) {
      background.stop();
      return;
    }
    final l = l10n();
    background.start(
      title: l.backgroundTitle,
      text: l.backgroundBody(receiver.deviceName),
    );
    if (!_asked) {
      _asked = true;
      notifier.requestPermission();
    }
  }
}
