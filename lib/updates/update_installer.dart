import 'update_installer_stub.dart'
    if (dart.library.io) 'update_installer_io.dart' as platform;

/// Downloads an installer and runs it. Only Ubuntu and Windows desktops
/// update themselves; Android updates from the release page and the web app
/// updates when it is deployed.
abstract class UpdateInstaller {
  /// `linux` or `windows`; null where the app can't update itself.
  String? get platform;

  /// Downloads [url] and returns the local path. [onProgress] gets 0..1.
  Future<String> download(
    String url,
    String fileName, {
    void Function(double progress)? onProgress,
  });

  /// SHA-256 of the file at [path] (lowercase hex).
  Future<String> sha256Of(String path);

  /// Installs the package at [path], then restarts Burner.
  Future<void> install(String path);
}

UpdateInstaller createUpdateInstaller() => platform.createUpdateInstaller();
