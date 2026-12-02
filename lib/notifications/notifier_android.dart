import 'dart:async';

import 'package:flutter/services.dart';

import 'app_notifier.dart';

/// Android notifications through `MainActivity.kt` (`burner/notifications`).
/// Taps and buttons come back as `onEvent` calls, also when the app was
/// closed and the foreground service kept it alive.
class AndroidNotifier implements AppNotifier {
  AndroidNotifier({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('burner/notifications') {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onEvent') {
        final args = Map<String, Object?>.from(call.arguments as Map);
        _events.add(NotificationEvent(
          id: args['id'] as String? ?? '',
          buttonId: args['button'] as String? ?? '',
          payload: args['payload'] as String? ?? '',
        ));
      }
      return null;
    });
  }

  final MethodChannel _channel;
  final _events = StreamController<NotificationEvent>.broadcast();

  @override
  Stream<NotificationEvent> get events => _events.stream;

  @override
  Future<bool> requestPermission() async =>
      await _channel.invokeMethod<bool>('requestPermission') ?? false;

  @override
  Future<void> show(AppNotification n) => _channel.invokeMethod<void>('show', {
        'id': n.id,
        'title': n.title,
        'body': n.body,
        'payload': n.payload,
        'lines': n.lines,
        'urgent': n.urgent,
        'timeoutMs': n.timeout?.inMilliseconds ?? 0,
        'buttons': [
          for (final b in n.buttons) {'id': b.id, 'label': b.label},
        ],
      });

  @override
  Future<void> cancel(String id) =>
      _channel.invokeMethod<void>('cancel', {'id': id});

  @override
  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _events.close();
  }
}
