import 'package:burner/services/share_intake.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('burner/share');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('parses files and text from the Android channel', () {
    final p = ShareIntake.payloadFromChannel({
      'files': [
        {'path': '/cache/shared/1/0/photo.jpg', 'name': 'photo.jpg', 'size': 42, 'mimeType': 'image/jpeg'},
        {'name': 'no-path'},
      ],
      'text': 'look at this',
    });
    expect(p.files.single.path, '/cache/shared/1/0/photo.jpg');
    expect(p.files.single.mimeType, 'image/jpeg');
    expect(p.text, 'look at this');
  });

  test('command-line arguments become files; flags are ignored', () {
    final p = ShareIntake.payloadFromArgs(['--verbose', '/home/a/report.pdf', 'file:///home/a/b%20c.png']);
    expect(p.files.map((f) => f.path), ['/home/a/report.pdf', '/home/a/b c.png']);
    expect(ShareIntake.payloadFromArgs(const []).isEmpty, isTrue);
  });

  test('cold-start share is held until taken', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'takeInitialShare');
      return {
        'files': [
          {'path': '/c/a.txt', 'name': 'a.txt', 'size': 1},
        ],
        'text': '',
      };
    });
    final intake = ShareIntake(isAndroid: true);
    var notified = 0;
    intake.addListener(() => notified++);
    await intake.start();

    expect(notified, 1);
    expect(intake.pending!.files.single.path, '/c/a.txt');
    final taken = intake.take();
    expect(taken!.files, hasLength(1));
    expect(intake.pending, isNull);
  });

  test('warm-start shares arrive through onShare and are merged', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => null);
    final intake = ShareIntake(isAndroid: true);
    await intake.start(args: const ['/home/a/x.pdf']);

    await messenger.handlePlatformMessage(
      'burner/share',
      const StandardMethodCodec().encodeMethodCall(const MethodCall('onShare', {
        'files': <Object>[],
        'text': 'https://example.com',
      })),
      (_) {},
    );
    final p = intake.take()!;
    expect(p.files.single.path, '/home/a/x.pdf');
    expect(p.text, 'https://example.com');
  });

  test('a native error is surfaced instead of a payload', () async {
    messenger.setMockMethodCallHandler(channel, (call) async => {'error': 'Permission revoked'});
    final intake = ShareIntake(isAndroid: true);
    await intake.start();
    expect(intake.pending, isNull);
    expect(intake.error, 'Permission revoked');
  });
}
