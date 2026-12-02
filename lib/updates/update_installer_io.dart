import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'update_installer.dart';

UpdateInstaller createUpdateInstaller() => IoUpdateInstaller();

class IoUpdateInstaller implements UpdateInstaller {
  IoUpdateInstaller({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;

  @override
  String? get platform =>
      Platform.isLinux ? 'linux' : (Platform.isWindows ? 'windows' : null);

  @override
  Future<String> download(
    String url,
    String fileName, {
    void Function(double progress)? onProgress,
  }) async {
    final dir = await Directory.systemTemp.createTemp('burner-update-');
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    final response = await _http.send(http.Request('GET', Uri.parse(url)));
    if (response.statusCode != 200) {
      throw HttpException('Download failed (${response.statusCode})');
    }
    final total = response.contentLength ?? 0;
    var received = 0;
    final sink = file.openWrite();
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress?.call(received / total);
      }
    } finally {
      await sink.close();
    }
    return file.path;
  }

  @override
  Future<String> sha256Of(String path) async =>
      (await sha256.bind(File(path).openRead()).first).toString();

  @override
  Future<void> install(String path) async {
    if (Platform.isLinux) {
      // pkexec shows the system password prompt; apt resolves dependencies.
      final result = await Process.run('pkexec', ['apt-get', 'install', '-y', path]);
      if (result.exitCode != 0) {
        throw ProcessException('pkexec', ['apt-get', 'install'], '${result.stderr}', result.exitCode);
      }
      await Process.start('/opt/burner/burner', const [], mode: ProcessStartMode.detached);
    } else if (Platform.isWindows) {
      // The installer closes this app, replaces it and starts it again.
      await Process.start(
        path,
        const ['/SILENT', '/CLOSEAPPLICATIONS', '/RESTARTAPPLICATIONS', '/NORESTART'],
        mode: ProcessStartMode.detached,
      );
    }
    exit(0);
  }
}
