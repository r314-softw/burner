import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Keeps Peteca alive while its window or screen is closed, so a device
/// that is "visible nearby" can still receive. On Android this is a
/// foreground service with a persistent "Peteca is visible" notification. On
/// Ubuntu the top-bar icon already keeps the app running, and elsewhere there
/// is nothing to do.
abstract class BackgroundHost {
  Future<void> start({required String title, required String text});
  Future<void> stop();
}

class NoBackgroundHost implements BackgroundHost {
  @override
  Future<void> start({required String title, required String text}) async {}

  @override
  Future<void> stop() async {}
}

/// Android foreground service (`ReceiverService.kt`) via `burner/background`.
class AndroidBackgroundHost implements BackgroundHost {
  AndroidBackgroundHost({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('burner/background');

  final MethodChannel _channel;

  @override
  Future<void> start({required String title, required String text}) async {
    try {
      await _channel.invokeMethod<void>('start', {'title': title, 'text': text});
    } on PlatformException {
      // Missing permission or restricted by the system: stay foreground-only.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException {
      // Nothing to stop.
    }
  }
}

BackgroundHost createBackgroundHost() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? AndroidBackgroundHost()
        : NoBackgroundHost();
