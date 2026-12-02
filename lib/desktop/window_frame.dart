import 'package:flutter/widgets.dart';

import 'window_frame_stub.dart'
    if (dart.library.io) 'window_frame_linux.dart' as platform;

/// Wraps the app in Peteca's own window chrome (title bar with minimize /
/// maximize / close and rounded corners) on the Ubuntu desktop. Everywhere
/// else, and when [enabled] is false, it returns [child] unchanged.
Widget buildWindowFrame(Widget child, {required bool enabled}) =>
    enabled ? platform.buildWindowFrame(child) : child;
