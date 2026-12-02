import 'dart:convert';

import 'package:http/http.dart' as http;

import 'release_info.dart';

/// Asks GitHub whether a newer Burner release exists for this platform.
class UpdateChecker {
  UpdateChecker({
    required this.currentVersion,
    required this.platform,
    http.Client? client,
    this.repo = 'r314-softw/burner',
  }) : _http = client ?? http.Client();

  final String currentVersion;

  /// `linux` or `windows`.
  final String platform;
  final String repo;
  final http.Client _http;

  /// The newest release if it is newer than [currentVersion]; null otherwise
  /// (including when offline or rate-limited: updates are best-effort).
  Future<ReleaseInfo?> check() async {
    try {
      final response = await _http.get(
        Uri.https('api.github.com', '/repos/$repo/releases/latest'),
        headers: const {'Accept': 'application/vnd.github+json'},
      );
      if (response.statusCode != 200) return null;
      final release = parseRelease(
        jsonDecode(response.body) as Map<String, dynamic>,
        platform,
      );
      if (release == null || compareVersions(release.version, currentVersion) <= 0) {
        return null;
      }
      return release;
    } catch (_) {
      return null;
    }
  }

  /// Downloads the release's checksum file and returns the expected SHA-256 of
  /// its installer, or null if it can't be found.
  Future<String?> expectedChecksum(ReleaseInfo release) async {
    final url = release.checksumsUrl;
    if (url == null) return null;
    final response = await _http.get(Uri.parse(url));
    if (response.statusCode != 200) return null;
    return checksumFor(response.body, release.assetName);
  }
}
