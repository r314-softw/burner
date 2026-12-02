import 'dart:async';

import 'notifier_stub.dart'
    if (dart.library.io) 'notifier_io.dart' as platform;

/// A button on a notification (Accept, Decline, Show in folder…).
class NotificationButton {
  const NotificationButton(this.id, this.label);

  final String id;
  final String label;
}

/// What to tell the user outside the app window.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.buttons = const [],
    this.payload = '',
    this.ongoing = false,
    this.lines = const [],
    this.urgent = false,
    this.timeout,
  });

  /// Showing a notification with the same id replaces it.
  final String id;
  final String title;
  final String body;
  final List<NotificationButton> buttons;

  /// Handed back with a tap or button press, e.g. a handshake id.
  final String payload;

  /// Stays until dismissed by the app (not used for transfers).
  final bool ongoing;

  /// Extra lines under the body, e.g. one per file of a request.
  final List<String> lines;

  /// Needs an answer now: pops up over other apps (Android full-screen /
  /// heads-up, Ubuntu critical urgency that stays until answered).
  final bool urgent;

  /// Removed after this long (a request expires).
  final Duration? timeout;
}

/// The user tapped a notification ([buttonId] empty) or one of its buttons.
class NotificationEvent {
  const NotificationEvent({
    required this.id,
    required this.buttonId,
    required this.payload,
  });

  final String id;
  final String buttonId;
  final String payload;

  bool get isTap => buttonId.isEmpty;
}

/// Desktop/Android notifications. A no-op where there's nothing to show them
/// with (web, tests).
abstract class AppNotifier {
  /// Taps and button presses, including ones that woke the app up.
  Stream<NotificationEvent> get events;

  /// Asks for permission where the OS requires it (Android 13+). True when
  /// notifications can be shown.
  Future<bool> requestPermission();

  Future<void> show(AppNotification notification);
  Future<void> cancel(String id);
  Future<void> dispose();
}

class NoNotifier implements AppNotifier {
  @override
  Stream<NotificationEvent> get events => const Stream.empty();

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> show(AppNotification notification) async {}

  @override
  Future<void> cancel(String id) async {}

  @override
  Future<void> dispose() async {}
}

AppNotifier createNotifier() => platform.createNotifier();
