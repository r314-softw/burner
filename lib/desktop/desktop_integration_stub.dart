import 'desktop_integration.dart';

DesktopIntegration createDesktopIntegration() => NoDesktopIntegration();

/// Web and mobile: nothing to integrate with.
class NoDesktopIntegration extends DesktopIntegration {
  @override
  bool get trayAvailable => false;

  @override
  bool get startsAtLogin => false;

  @override
  CloseBehavior get closeBehavior => CloseBehavior.quit;

  @override
  Future<void> start({
    required TrayActions actions,
    required Future<CloseBehavior?> Function() onCloseRequested,
  }) async {}

  @override
  Future<void> updateMenu(TrayLabels labels, {required bool visibleNearby}) async {}

  @override
  Future<void> setStartsAtLogin(bool value) async {}

  @override
  Future<void> setCloseBehavior(CloseBehavior value) async {}

  @override
  Future<void> showWindow() async {}

  @override
  Future<void> quit() async {}
}
