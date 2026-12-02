import 'package:flutter/widgets.dart';

import 'window_frame_stub.dart'
    if (dart.library.io) 'window_frame_linux.dart' as platform;

/// Wraps the app in Peteca's own window chrome (title bar with minimize /
/// maximize / close and rounded corners) on the Ubuntu desktop. Everywhere
/// else, and when [enabled] is false, it returns [child] unchanged.
Widget buildWindowFrame(Widget child, {required bool enabled}) =>
    enabled ? platform.buildWindowFrame(child) : child;

/// The desktop window has one fixed size (Ubuntu and Windows). The native
/// runners open it at this size too (`my_application.cc`, `main.cpp`).
class DesktopWindow {
  const DesktopWindow._();

  static const width = 960.0;
  static const height = 680.0;

  /// Locks the window to [width] x [height]; a no-op on web and Android.
  static Future<void> lockSize() => platform.lockWindowSize(width, height);
}
