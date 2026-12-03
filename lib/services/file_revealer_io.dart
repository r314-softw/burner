import 'dart:io';

import 'android_files.dart';
import 'saved_file.dart';

Future<bool> reveal(SavedFile file) async {
  if (Platform.isAndroid) {
    return file.androidSaved && await const AndroidFiles().revealDownloads();
  }
  final path = file.path;
  if (Platform.isLinux && path != null) return revealOnLinux(path);
  return false;
}

/// Selects [path] in the file manager over D-Bus (FileManager1), or just
/// opens its folder with xdg-open.
Future<bool> revealOnLinux(String path) async {
  if (await _run('dbus-send', [
    '--session',
    '--dest=org.freedesktop.FileManager1',
    '--type=method_call',
    '/org/freedesktop/FileManager1',
    'org.freedesktop.FileManager1.ShowItems',
    'array:string:${Uri.file(path)}',
    'string:',
  ])) {
    return true;
  }
  return _run('xdg-open', [File(path).parent.path]);
}

Future<bool> _run(String executable, List<String> args) async {
  try {
    final result = await Process.run(executable, args);
    return result.exitCode == 0;
  } on ProcessException {
    return false;
  }
}
