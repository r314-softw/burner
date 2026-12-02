import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import 'desktop_integration.dart';
import 'desktop_integration_stub.dart';

DesktopIntegration createDesktopIntegration() =>
    !kIsWeb && Platform.isLinux ? LinuxDesktopIntegration() : NoDesktopIntegration();

/// Top-bar icon via AppIndicator (Ubuntu ships the extension enabled), close
/// to tray via window_manager, and an XDG autostart entry for "start with
/// Ubuntu". If the indicator can't be created the window just closes normally.
class LinuxDesktopIntegration extends DesktopIntegration with TrayListener, WindowListener {
  static const _closeKey = 'burner.desktop.closeBehavior';
  static const trayIcon = 'assets/tray/burner_tray.png';

  /// Argument used by the autostart entry; the Linux runner then skips
  /// showing the window on the first frame.
  static const hiddenFlag = '--hidden';

  bool _tray = false;
  CloseBehavior _close = CloseBehavior.ask;
  TrayActions? _actions;
  Future<CloseBehavior?> Function()? _ask;

  @override
  bool get customFrame => true;

  @override
  bool get trayAvailable => _tray;

  @override
  CloseBehavior get closeBehavior => _close;

  @override
  bool get startsAtLogin => _autostartFile.existsSync();

  File get _autostartFile {
    final config = Platform.environment['XDG_CONFIG_HOME'] ??
        '${Platform.environment['HOME'] ?? ''}/.config';
    return File('$config/autostart/com.example.burner.desktop');
  }

  @override
  Future<void> start({
    required TrayActions actions,
    required Future<CloseBehavior?> Function() onCloseRequested,
  }) async {
    _actions = actions;
    _ask = onCloseRequested;
    try {
      final prefs = await SharedPreferences.getInstance();
      _close = CloseBehavior.values.asNameMap()[prefs.getString(_closeKey)] ?? CloseBehavior.ask;
    } catch (_) {}
    try {
      await windowManager.ensureInitialized();
      await trayManager.setIcon(trayIcon);
      trayManager.addListener(this);
      _tray = true;
      windowManager.addListener(this);
      await windowManager.setPreventClose(true);
    } catch (_) {
      _tray = false; // No indicator support: keep normal window behaviour.
    }
    notifyListeners();
  }

  @override
  Future<void> updateMenu(TrayLabels labels, {required bool visibleNearby}) async {
    if (!_tray) return;
    await trayManager.setContextMenu(Menu(items: [
      MenuItem(key: 'open', label: labels.open),
      MenuItem.separator(),
      MenuItem(key: 'send', label: labels.sendFiles),
      MenuItem(key: 'receive', label: labels.receive),
      MenuItem.checkbox(key: 'visible', label: labels.beVisible, checked: visibleNearby),
      MenuItem.separator(),
      MenuItem.checkbox(key: 'autostart', label: labels.startAtLogin, checked: startsAtLogin),
      MenuItem(key: 'quit', label: labels.quit),
    ]));
    // Not every tray backend has tooltips (tray_manager 0.5 on Linux
    // doesn't), so it's best-effort and set after the menu.
    try {
      await trayManager.setToolTip(labels.tooltip);
    } catch (_) {}
  }

  @override
  void onTrayIconMouseDown() => showWindow();

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    final actions = _actions;
    if (actions == null) return;
    switch (menuItem.key) {
      case 'open':
        showWindow();
      case 'send':
        showWindow().then((_) => actions.sendFiles());
      case 'receive':
        showWindow().then((_) => actions.openTab(1));
      case 'visible':
        actions.toggleVisible();
      case 'autostart':
        setStartsAtLogin(!startsAtLogin);
      case 'quit':
        quit();
    }
  }

  @override
  void onWindowClose() async {
    if (!_tray) return windowManager.destroy();
    var behavior = _close;
    if (behavior == CloseBehavior.ask) {
      final choice = await _ask?.call();
      if (choice == null) return; // dialog dismissed: stay open
      behavior = choice;
      await setCloseBehavior(choice);
    }
    if (behavior == CloseBehavior.quit) {
      await quit();
    } else {
      await windowManager.hide();
    }
  }

  @override
  Future<void> setCloseBehavior(CloseBehavior value) async {
    _close = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_closeKey, value.name);
    } catch (_) {}
  }

  @override
  Future<void> setStartsAtLogin(bool value) async {
    final file = _autostartFile;
    if (value) {
      await file.parent.create(recursive: true);
      await file.writeAsString('''
[Desktop Entry]
Type=Application
Name=Peteca
Comment=Send files and text between your devices
Exec=${Platform.resolvedExecutable} $hiddenFlag
Icon=com.example.burner
Terminal=false
X-GNOME-Autostart-enabled=true
''');
    } else if (await file.exists()) {
      await file.delete();
    }
    notifyListeners();
  }

  @override
  Future<void> showWindow() async {
    if (!_tray) return;
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  Future<void> quit() async {
    try {
      await trayManager.destroy();
      await windowManager.setPreventClose(false);
      await windowManager.destroy();
    } finally {
      exit(0);
    }
  }

  @override
  void dispose() {
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    super.dispose();
  }
}
