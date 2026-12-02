import 'dart:io';

import 'package:flutter/services.dart';

/// Where [AndroidFiles.saveToDownloads] put a file.
class AndroidSaved {
  const AndroidSaved({required this.uri, required this.display});

  /// `content://` URI of the saved file.
  final String uri;

  /// Human-readable location, e.g. `Download/Peteca/report.pdf`.
  final String display;
}

/// Android-only file helpers, implemented in `MainActivity.kt` on the
/// `burner/files` channel.
class AndroidFiles {
  const AndroidFiles({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('burner/files');

  final MethodChannel _channel;

  /// Copies [source] into the public `Download/Peteca` folder (no dialog).
  /// Returns null where that isn't supported (Android 9 and older), so the
  /// caller can fall back to the system "save as" dialog.
  Future<AndroidSaved?> saveToDownloads(
    File source, {
    required String name,
    required String mimeType,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<String, String>(
        'saveToDownloads',
        {'path': source.path, 'name': name, 'mimeType': mimeType},
      );
      if (result == null) return null;
      return AndroidSaved(uri: result['uri']!, display: result['display']!);
    } on PlatformException catch (e) {
      if (e.code == 'UNSUPPORTED') return null;
      rethrow;
    }
  }

  /// A scratch folder in the app cache (path_provider's JNI lookup fails on
  /// the shared engine, so Android asks the app directly).
  Future<Directory> cacheDir() async =>
      Directory((await _channel.invokeMethod<String>('cacheDir'))!);

  /// Opens the folder Peteca saves into in the Files app.
  Future<bool> revealDownloads() async {
    try {
      return await _channel.invokeMethod<bool>('revealDownloads') ?? false;
    } on PlatformException {
      return false;
    }
  }
}
