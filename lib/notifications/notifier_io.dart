import 'dart:io';

import 'app_notifier.dart';
import 'notifier_android.dart';
import 'notifier_linux.dart';

AppNotifier createNotifier() {
  if (Platform.isAndroid) return AndroidNotifier();
  if (Platform.isLinux) return LinuxNotifier();
  return NoNotifier();
}
