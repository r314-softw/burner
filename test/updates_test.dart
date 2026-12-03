import 'dart:convert';

import 'package:burner/updates/release_info.dart';
import 'package:burner/updates/update_checker.dart';
import 'package:burner/updates/update_controller.dart';
import 'package:burner/updates/update_installer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sum = 'a' * 64;

Map<String, dynamic> releaseJson(String tag, {bool deb = true}) => {
      'tag_name': tag,
      'body': 'Notes',
      'assets': [
        if (deb)
          {
            'name': 'burner_${tag.substring(1)}_amd64.deb',
            'browser_download_url': 'https://x/deb',
            'size': 10,
          },
        {'name': 'burner-setup-${tag.substring(1)}.exe', 'browser_download_url': 'https://x/exe', 'size': 20},
        {'name': 'burner-${tag.substring(1)}.apk', 'browser_download_url': 'https://x/apk', 'size': 30},
        {'name': 'SHA256SUMS.txt', 'browser_download_url': 'https://x/sums', 'size': 1},
      ],
    };

class FakeInstaller implements UpdateInstaller {
  FakeInstaller({String? hash}) : hash = hash ?? sum;

  String hash;
  final installed = <String>[];

  @override
  String? get platform => 'linux';

  @override
  Future<String> download(String url, String fileName, {void Function(double)? onProgress}) async {
    onProgress?.call(1);
    return '/tmp/$fileName';
  }

  @override
  Future<String> sha256Of(String path) async => hash;

  @override
  Future<void> install(String path) async => installed.add(path);
}

UpdateChecker checker(String current, Map<String, dynamic> json, {String platform = 'linux'}) =>
    UpdateChecker(
      currentVersion: current,
      platform: platform,
      client: MockClient((request) async {
        if (request.url.path.endsWith('/latest')) return http.Response(jsonEncode(json), 200);
        return http.Response('$sum  burner_1.5.0_amd64.deb\n${'b' * 64}  other.txt\n', 200);
      }),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('versions', () {
    test('compare numerically, ignoring build and pre-release parts', () {
      expect(compareVersions('1.10.0', '1.9.3'), greaterThan(0));
      expect(compareVersions('1.4.0+5', '1.4.0'), 0);
      expect(compareVersions('1.4.0-beta', '1.4.0'), 0);
      expect(compareVersions('1.3.9', '1.4.0'), lessThan(0));
    });

    test('the right installer is chosen per platform', () {
      expect(parseRelease(releaseJson('v1.5.0'), 'linux')!.assetName, 'burner_1.5.0_amd64.deb');
      expect(parseRelease(releaseJson('v1.5.0'), 'windows')!.assetName, 'burner-setup-1.5.0.exe');
      expect(parseRelease(releaseJson('v1.5.0'), 'android'), isNull);
      expect(parseRelease(releaseJson('v1.5.0', deb: false), 'linux'), isNull);
    });

    test('checksums are found by file name', () {
      expect(checksumFor('$sum  a.deb\n${'c' * 64} *b.exe\n', 'b.exe'), 'c' * 64);
      expect(checksumFor('$sum  a.deb', 'missing'), isNull);
    });
  });

  group('checker', () {
    test('finds a newer release', () async {
      final found = await checker('1.4.0', releaseJson('v1.5.0')).check();
      expect(found!.version, '1.5.0');
    });

    test('ignores the same or an older release', () async {
      expect(await checker('1.5.0', releaseJson('v1.5.0')).check(), isNull);
      expect(await checker('2.0.0', releaseJson('v1.5.0')).check(), isNull);
    });

    test('is quiet when GitHub is unreachable', () async {
      final c = UpdateChecker(
        currentVersion: '1.0.0',
        platform: 'linux',
        client: MockClient((_) async => http.Response('nope', 500)),
      );
      expect(await c.check(), isNull);
    });
  });

  group('controller', () {
    UpdateController controller(FakeInstaller installer) => UpdateController(
          checker: checker('1.4.0', releaseJson('v1.5.0')),
          installer: installer,
          every: const Duration(hours: 1),
        );

    test('downloads a verified update by itself, then installs on request', () async {
      final installer = FakeInstaller();
      final c = controller(installer);
      await c.start();
      expect(c.stage, UpdateStage.ready);
      expect(c.showBanner, isTrue);

      await c.installNow();
      expect(installer.installed, ['/tmp/burner_1.5.0_amd64.deb']);
      c.dispose();
    });

    test('refuses a download whose checksum does not match', () async {
      final installer = FakeInstaller(hash: 'f' * 64);
      final c = controller(installer);
      await c.start();
      expect(c.stage, UpdateStage.failed);
      await c.installNow();
      expect(installer.installed, isEmpty);
      c.dispose();
    });

    test('with automatic updates off it only tells you, and downloads on demand', () async {
      SharedPreferences.setMockInitialValues({'burner.updates.auto': false});
      final installer = FakeInstaller();
      final c = controller(installer);
      await c.start();
      expect(c.stage, UpdateStage.idle, reason: 'no automatic check');
      await c.checkNow();
      expect(c.stage, UpdateStage.available);
      await c.installNow();
      expect(installer.installed, hasLength(1));
      c.dispose();
    });

    test('dismissing hides the banner for that version', () async {
      final c = controller(FakeInstaller());
      await c.start();
      c.dismiss();
      expect(c.showBanner, isFalse);
      c.dispose();
    });
  });
}
