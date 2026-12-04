import 'dart:convert';

import 'package:burner/ui/theme.dart';
import 'package:burner/ui/widgets/file_thumb.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// A 1×1 PNG.
final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

void main() {
  test('type label is the short extension', () {
    expect(fileTypeLabel('beach.jpg'), 'JPG');
    expect(fileTypeLabel('Q4 report.PDF'), 'PDF');
    expect(fileTypeLabel('notes'), '');
    expect(fileTypeLabel('.bashrc'), '');
    expect(fileTypeLabel('x.verylongext'), '');
  });

  Future<void> pump(WidgetTester tester, XFile file, int size) async {
    await tester.pumpWidget(MaterialApp(
      theme: BurnerTheme.dark(),
      home: Scaffold(body: FileThumb(file: file, size: size)),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }

  testWidgets('pictures show themselves', (tester) async {
    await pump(tester, XFile.fromData(png, name: 'dot.png', mimeType: 'image/png'), png.length);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('other files show their type icon', (tester) async {
    await pump(tester, XFile.fromData(utf8.encode('%PDF'), name: 'a.pdf'), 4);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(Icon), findsOneWidget);
  });

  testWidgets('huge pictures are not read', (tester) async {
    await pump(tester, XFile.fromData(png, name: 'big.png', mimeType: 'image/png'),
        FileThumb.maxPreviewBytes + 1);
    expect(find.byType(Image), findsNothing);
  });
}
