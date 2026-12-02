import 'dart:io';

import 'package:burner/services/android_files.dart';
import 'package:burner/services/saved_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('burner/files');

  void handle(Future<Object?>? Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
  }

  test('saveToDownloads returns where the file went', () async {
    MethodCall? seen;
    handle((call) async {
      seen = call;
      return {'uri': 'content://media/1', 'display': 'Download/Burner/a.pdf'};
    });
    final saved = await const AndroidFiles().saveToDownloads(
      File('/tmp/x'),
      name: 'a.pdf',
      mimeType: 'application/pdf',
    );
    expect(saved!.display, 'Download/Burner/a.pdf');
    expect(seen!.arguments['name'], 'a.pdf');
  });

  test('older Android falls back (null) instead of failing', () async {
    handle((call) async => throw PlatformException(code: 'UNSUPPORTED'));
    final saved = await const AndroidFiles()
        .saveToDownloads(File('/tmp/x'), name: 'a', mimeType: 'text/plain');
    expect(saved, isNull);
  });

  test('revealDownloads reports whether a file manager opened', () async {
    handle((call) async => call.method == 'revealDownloads' ? true : null);
    expect(await const AndroidFiles().revealDownloads(), isTrue);
  });

  test('only files with a known location can be revealed', () {
    expect(const SavedFile(name: 'a', path: '/home/u/Downloads/a').canReveal, isTrue);
    expect(const SavedFile(name: 'a', androidSaved: true).canReveal, isTrue);
    expect(const SavedFile(name: 'a', browserDownload: true).canReveal, isFalse);
  });
}
