import 'dart:io';
import 'dart:typed_data';

import 'android_files.dart';
import 'saved_file.dart';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<SavedFile?> saveFile(String fileName, Uint8List bytes, String mimeType) async {
  if (Platform.isAndroid) {
    final saved = await _saveToAndroidDownloads(fileName, bytes, mimeType);
    if (saved != null) return saved;
  }
  if (Platform.isAndroid || Platform.isIOS) {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
    return uri == null ? null : SavedFile(name: fileName);
  }

  final dir = await getDownloadsDirectory() ??
      Directory(Platform.environment['HOME'] ?? Directory.current.path);
  await dir.create(recursive: true);
  final file = await _uniqueFile(dir, fileName);
  await file.writeAsBytes(bytes, flush: true);
  return SavedFile(name: fileName, path: file.path);
}

/// Saves straight into Download/Peteca without asking where; null when the
/// device can't (Android 9 and older), so the caller falls back to the dialog.
Future<SavedFile?> _saveToAndroidDownloads(
  String fileName,
  Uint8List bytes,
  String mimeType,
) async {
  const android = AndroidFiles();
  final temp = await android.cacheDir();
  final source = File('${temp.path}${Platform.pathSeparator}${DateTime.now().microsecondsSinceEpoch}');
  try {
    await source.writeAsBytes(bytes, flush: true);
    final saved = await android.saveToDownloads(source, name: fileName, mimeType: mimeType);
    return saved == null
        ? null
        : SavedFile(name: fileName, path: saved.display, androidSaved: true);
  } finally {
    if (await source.exists()) await source.delete();
  }
}

/// `report.pdf` -> `report (1).pdf` if the name is taken.
Future<File> _uniqueFile(Directory dir, String fileName) async {
  final safe = fileName.replaceAll(RegExp(r'[/\\\x00]'), '_');
  final dot = safe.lastIndexOf('.');
  final base = dot > 0 ? safe.substring(0, dot) : safe;
  final ext = dot > 0 ? safe.substring(dot) : '';
  var candidate = File('${dir.path}${Platform.pathSeparator}$safe');
  for (var i = 1; await candidate.exists(); i++) {
    candidate = File('${dir.path}${Platform.pathSeparator}$base ($i)$ext');
  }
  return candidate;
}
