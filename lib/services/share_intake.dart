import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Content handed to Peteca from outside the app.
class SharedPayload {
  const SharedPayload({this.files = const [], this.text = ''});

  final List<XFile> files;
  final String text;

  bool get isEmpty => files.isEmpty && text.trim().isEmpty;
}

/// Collects content shared *into* Peteca and holds it until the Send page
/// takes it:
/// - Android: "Share → Peteca" from the system share sheet (see
///   `MainActivity.kt`, channel `burner/share`), on cold and warm start.
/// - Linux: file paths passed on the command line (`burner a.pdf b.png`,
///   "Open With Peteca").
///
/// The payload survives the sign-in screen: it's only cleared by [take].
class ShareIntake extends ChangeNotifier {
  ShareIntake({MethodChannel? channel, bool? isAndroid})
      : _channel = channel ?? const MethodChannel('burner/share'),
        _isAndroid = isAndroid ??
            (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  final MethodChannel _channel;
  final bool _isAndroid;
  SharedPayload? _pending;
  String? _error;

  /// Content waiting for the Send page, if any.
  SharedPayload? get pending => _pending;

  /// Problem reading the last share (e.g. the sending app revoked access).
  String? get error => _error;

  /// Starts listening. [args] are the process arguments (Linux desktop).
  Future<void> start({List<String> args = const []}) async {
    final fromArgs = payloadFromArgs(args);
    if (!fromArgs.isEmpty) _offer(fromArgs);
    if (!_isAndroid) return;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onShare') _offerRaw(call.arguments);
    });
    try {
      _offerRaw(await _channel.invokeMethod<Object?>('takeInitialShare'));
    } on MissingPluginException {
      // Running in a test or an embedding without the native side.
    }
  }

  /// Hands content to the Send page from inside the app (e.g. the Ubuntu
  /// top-bar "Send files…" item).
  void offer(SharedPayload payload) {
    if (!payload.isEmpty) _offer(payload);
  }

  /// Returns and clears the pending payload.
  SharedPayload? take() {
    final p = _pending;
    _pending = null;
    _error = null;
    return p;
  }

  void _offerRaw(Object? raw) {
    if (raw is! Map) return;
    final error = raw['error'];
    if (error is String) {
      _error = error;
      notifyListeners();
      return;
    }
    final payload = payloadFromChannel(raw);
    if (!payload.isEmpty) _offer(payload);
  }

  void _offer(SharedPayload payload) {
    final existing = _pending;
    _pending = existing == null
        ? payload
        : SharedPayload(
            files: [...existing.files, ...payload.files],
            text: [existing.text, payload.text].where((t) => t.isNotEmpty).join('\n'),
          );
    notifyListeners();
  }

  /// Parses the map sent by `MainActivity.kt`.
  @visibleForTesting
  static SharedPayload payloadFromChannel(Map<dynamic, dynamic> raw) {
    final files = <XFile>[];
    for (final f in (raw['files'] as List? ?? const [])) {
      if (f is! Map || f['path'] is! String) continue;
      files.add(XFile(
        f['path'] as String,
        name: f['name'] as String?,
        mimeType: f['mimeType'] as String?,
        length: (f['size'] as num?)?.toInt(),
      ));
    }
    return SharedPayload(files: files, text: (raw['text'] as String?) ?? '');
  }

  /// File arguments from the command line. Flags (`--foo`) are ignored;
  /// `file://` URIs (as file managers pass them) are converted to paths.
  @visibleForTesting
  static SharedPayload payloadFromArgs(List<String> args) {
    final files = <XFile>[];
    for (final arg in args) {
      if (arg.isEmpty || arg.startsWith('-')) continue;
      final path = arg.startsWith('file://') ? Uri.parse(arg).toFilePath() : arg;
      files.add(XFile(path));
    }
    return SharedPayload(files: files);
  }
}
