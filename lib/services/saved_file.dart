/// Result of saving a downloaded file; the UI phrases it.
class SavedFile {
  const SavedFile({required this.name, this.path, this.browserDownload = false});

  final String name;

  /// Absolute path when written straight to disk (desktop).
  final String? path;

  /// True when handed to the browser's download manager (web).
  final bool browserDownload;
}
