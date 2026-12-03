import 'update_installer.dart';

UpdateInstaller createUpdateInstaller() => _Unsupported();

class _Unsupported implements UpdateInstaller {
  @override
  String? get platform => null;

  @override
  Future<String> download(String url, String fileName,
          {void Function(double progress)? onProgress}) =>
      throw UnsupportedError('Self-update is not available here');

  @override
  Future<String> sha256Of(String path) =>
      throw UnsupportedError('Self-update is not available here');

  @override
  Future<void> install(String path) =>
      throw UnsupportedError('Self-update is not available here');
}
