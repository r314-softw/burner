import 'dart:io';

import 'package:flutter/services.dart';

/// Ubuntu: the systemd machine id. Android: ANDROID_ID (`burner/files`,
/// FilesChannel.kt). Elsewhere nothing, so a stored random id is used.
Future<String?> deviceSource() async {
  if (Platform.isLinux) {
    for (final path in ['/etc/machine-id', '/var/lib/dbus/machine-id']) {
      try {
        final id = (await File(path).readAsString()).trim();
        if (id.isNotEmpty) return 'linux:$id';
      } catch (_) {}
    }
    return null;
  }
  if (Platform.isAndroid) {
    final id = await const MethodChannel('burner/files').invokeMethod<String>('deviceId');
    return id == null || id.isEmpty ? null : 'android:$id';
  }
  return null;
}
