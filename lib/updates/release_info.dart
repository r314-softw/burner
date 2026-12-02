/// A published Burner release that this platform can install.
class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.notes,
    required this.assetName,
    required this.assetUrl,
    required this.assetSize,
    this.checksumsUrl,
  });

  /// `1.4.0` (without the leading `v`).
  final String version;
  final String notes;
  final String assetName;
  final String assetUrl;
  final int assetSize;

  /// `SHA256SUMS.txt` of the release, used to verify the download.
  final String? checksumsUrl;
}

/// Compares dotted versions (`1.10.0` > `1.9.3`). Build metadata and
/// pre-release suffixes (`1.4.0+5`, `1.4.0-beta`) are ignored.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v
      .split(RegExp(r'[+-]'))
      .first
      .split('.')
      .map((p) => int.tryParse(p) ?? 0)
      .toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 3; i++) {
    final c = (i < x.length ? x[i] : 0).compareTo(i < y.length ? y[i] : 0);
    if (c != 0) return c;
  }
  return 0;
}

/// Which release asset installs on [platform] (`linux`, `windows`), or null.
bool assetMatches(String platform, String name) => switch (platform) {
      'linux' => name.endsWith('_amd64.deb'),
      'windows' => name.endsWith('.exe') && name.contains('setup'),
      _ => false,
    };

/// Reads GitHub's `releases/latest` JSON. Returns null if the release has no
/// asset for [platform].
ReleaseInfo? parseRelease(Map<String, dynamic> json, String platform) {
  final tag = (json['tag_name'] as String? ?? '').replaceFirst(RegExp('^v'), '');
  final assets = (json['assets'] as List? ?? const []).cast<Map<String, dynamic>>();
  Map<String, dynamic>? asset;
  String? sums;
  for (final a in assets) {
    final name = a['name'] as String? ?? '';
    if (assetMatches(platform, name)) asset = a;
    if (name == 'SHA256SUMS.txt') sums = a['browser_download_url'] as String?;
  }
  if (tag.isEmpty || asset == null) return null;
  return ReleaseInfo(
    version: tag,
    notes: json['body'] as String? ?? '',
    assetName: asset['name'] as String,
    assetUrl: asset['browser_download_url'] as String,
    assetSize: (asset['size'] as num?)?.toInt() ?? 0,
    checksumsUrl: sums,
  );
}

/// Finds the SHA-256 of [fileName] in a `sha256sum`-style file.
String? checksumFor(String sums, String fileName) {
  for (final line in sums.split('\n')) {
    final m = RegExp(r'^([0-9a-fA-F]{64})\s+\*?(.+?)\s*$').firstMatch(line);
    if (m != null && m.group(2) == fileName) return m.group(1)!.toLowerCase();
  }
  return null;
}
