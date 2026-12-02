import 'package:flutter/foundation.dart';

import 'desktop_integration_stub.dart'
    if (dart.library.io) 'desktop_integration_linux.dart' as platform;

/// Labels for the top-bar menu, localized by the caller.
class TrayLabels {
  const TrayLabels({
    required this.tooltip,
    required this.open,
    required this.sendFiles,
    required this.receive,
    required this.beVisible,
    required this.startAtLogin,
    required this.quit,
  });

  final String tooltip;
  final String open;
  final String sendFiles;
  final String receive;
  final String beVisible;
  final String startAtLogin;
  final String quit;
}

/// What the top-bar menu can ask the app to do.
class TrayActions {
  const TrayActions({
    required this.openTab,
    required this.sendFiles,
    required this.toggleVisible,
  });

  /// Shows the window on a tab (0 Send, 1 Receive, 2 My drops).
  final void Function(int tab) openTab;

  /// Opens the file chooser and puts the picked files on Send.
  final VoidCallback sendFiles;

  /// Turns "Be visible nearby" on or off.
  final VoidCallback toggleVisible;
}

/// How closing the main window behaves when the top-bar icon is available.
enum CloseBehavior { ask, hideToTray, quit }

/// Ubuntu desktop integration: a flame icon in the top bar (AppIndicator)
/// with a menu, closing the window to the tray, and "start with Ubuntu".
/// A no-op on web and Android.
abstract class DesktopIntegration extends ChangeNotifier {
  /// Burner draws its own title bar and rounded corners (Ubuntu desktop).
  bool get customFrame => false;

  /// True once the top-bar icon is showing.
  bool get trayAvailable;

  /// Whether Burner starts (hidden, in the top bar) when you log in.
  bool get startsAtLogin;

  CloseBehavior get closeBehavior;

  /// Sets up the tray and window handling. [onCloseRequested] is asked what
  /// to do the first time the window is closed (returns the user's choice).
  Future<void> start({
    required TrayActions actions,
    required Future<CloseBehavior?> Function() onCloseRequested,
  });

  /// Rebuilds the menu (labels changed, or "Be visible" toggled).
  Future<void> updateMenu(TrayLabels labels, {required bool visibleNearby});

  Future<void> setStartsAtLogin(bool value);
  Future<void> setCloseBehavior(CloseBehavior value);

  /// Brings the window to the front.
  Future<void> showWindow();

  Future<void> quit();
}

DesktopIntegration createDesktopIntegration() => platform.createDesktopIntegration();
