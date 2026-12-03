import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A Nearby request pushed by FCM: open [handshakeId]. [button] is the
/// notification button the user pressed (`accept`, `decline`), or empty for
/// a tap or a push that arrived while the app was running.
class PushRequest {
  const PushRequest(this.handshakeId, {this.button = ''});

  final String handshakeId;
  final String button;
}

/// The device's push connection. Android talks to Firebase Cloud Messaging
/// in `PushChannel.kt` (`burner/push`); elsewhere there is no push.
abstract class PushChannel {
  /// The current FCM token, or null when push isn't available.
  Future<String?> token();

  /// New tokens (FCM rotates them now and then).
  Stream<String> get tokens;

  /// Requests pushed while the app runs, and taps on push notifications.
  Stream<PushRequest> get requests;

  /// The push notification that launched the app, if any.
  Future<PushRequest?> takeInitial();
}

class NoPush implements PushChannel {
  const NoPush();

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokens => const Stream.empty();

  @override
  Stream<PushRequest> get requests => const Stream.empty();

  @override
  Future<PushRequest?> takeInitial() async => null;
}

class AndroidPush implements PushChannel {
  AndroidPush({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('burner/push') {
    _channel.setMethodCallHandler((call) async {
      final args = call.arguments is Map
          ? Map<String, Object?>.from(call.arguments as Map)
          : const <String, Object?>{};
      switch (call.method) {
        case 'onToken':
          final token = args['token'] as String? ?? '';
          if (token.isNotEmpty) _tokens.add(token);
        case 'onRequest':
          final request = _parse(args);
          if (request != null) _requests.add(request);
      }
      return null;
    });
  }

  final MethodChannel _channel;
  final _tokens = StreamController<String>.broadcast();
  final _requests = StreamController<PushRequest>.broadcast();

  static PushRequest? _parse(Map<String, Object?>? args) {
    final id = args?['handshakeId'] as String? ?? '';
    if (id.isEmpty) return null;
    return PushRequest(id, button: args?['button'] as String? ?? '');
  }

  @override
  Future<String?> token() async {
    try {
      return await _channel.invokeMethod<String>('getToken');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Stream<String> get tokens => _tokens.stream;

  @override
  Stream<PushRequest> get requests => _requests.stream;

  @override
  Future<PushRequest?> takeInitial() async {
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'takeInitial',
      );
      return raw == null ? null : _parse(Map<String, Object?>.from(raw));
    } on MissingPluginException {
      return null;
    }
  }
}

PushChannel createPushChannel() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? AndroidPush()
    : const NoPush();
