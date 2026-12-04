import 'package:web/web.dart' as web;

/// The browser's traits. Weaker than a device id: identical setups share it,
/// and a different browser on the same computer gets another one.
Future<String?> deviceSource() async {
  final n = web.window.navigator;
  final s = web.window.screen;
  return [
    'web',
    n.userAgent,
    n.language,
    n.hardwareConcurrency,
    s.width,
    s.height,
    s.colorDepth,
    web.window.devicePixelRatio,
    DateTime.now().timeZoneOffset.inMinutes,
  ].join('|');
}
