import 'dart:convert';

import 'package:http/http.dart' as http;

/// Where an error happened, taken from the first frame of our own code.
class StackLocation {
  const StackLocation(this.file, this.line, this.function);

  final String file;
  final int line;
  final String function;

  static const unknown = StackLocation('unknown', 0, 'unknown');

  // VM:  #0      DropService.create (package:burner/services/drop_service.dart:212:9)
  static final _vm = RegExp(r'^#\d+\s+(.+?) \((.+?):(\d+)(?::\d+)?\)$');
  // Web: packages/burner/services/drop_service.dart 212:9  create
  static final _web = RegExp(r'^(\S+) (\d+)(?::\d+)?\s+(.+)$');

  /// Prefers a frame from this app (`burner/`) over Flutter or Dart internals.
  static StackLocation parse(StackTrace? trace) {
    if (trace == null) return unknown;
    StackLocation? first;
    for (final raw in trace.toString().split('\n')) {
      final line = raw.trim();
      StackLocation? frame;
      final vm = _vm.firstMatch(line);
      final web = vm == null ? _web.firstMatch(line) : null;
      if (vm != null) {
        frame = StackLocation(vm[2]!, int.parse(vm[3]!), vm[1]!);
      } else if (web != null) {
        frame = StackLocation(web[1]!, int.parse(web[2]!), web[3]!);
      }
      if (frame == null) continue;
      first ??= frame;
      if (frame.file.contains('burner/')) return frame;
    }
    return first ?? unknown;
  }
}

/// Reports errors to Google Cloud Error Reporting (`events:report`), which
/// accepts the Firebase API key, so crashes need no backend or SDK. Errors
/// show up grouped in the Cloud console (Error Reporting), which can email
/// on new and recurring errors.
class ErrorReporter {
  ErrorReporter({
    required this.projectId,
    required this.apiKey,
    http.Client? client,
    this.maxPerRun = 20,
  }) : _http = client ?? http.Client();

  final String projectId;
  final String apiKey;

  /// A crash loop must not turn into thousands of reports.
  final int maxPerRun;
  final http.Client _http;
  final _seen = <String>{};

  Uri get _endpoint => Uri.https(
        'clouderrorreporting.googleapis.com',
        '/v1beta1/projects/$projectId/events:report',
        {'key': apiKey},
      );

  /// Sends [error] once per run for each distinct type and place.
  Future<void> report(
    Object error,
    StackTrace? stack, {
    required String service,
    required String version,
    bool fatal = false,
    String? where,
  }) async {
    var at = StackLocation.parse(stack);
    if (stack == null && where != null) at = StackLocation('handled', 0, where);
    final key = '${error.runtimeType}@${at.file}:${at.line}/${where ?? ''}';
    if (_seen.length >= maxPerRun || !_seen.add(key)) return;
    try {
      await _http.post(
        _endpoint,
        headers: const {'content-type': 'application/json'},
        body: jsonEncode(payload(error, stack, at,
            service: service, version: version, fatal: fatal, where: where)),
      );
    } catch (_) {}
  }

  static Map<String, Object> payload(
    Object error,
    StackTrace? stack,
    StackLocation at, {
    required String service,
    required String version,
    required bool fatal,
    String? where,
  }) {
    final head = _clip('${fatal ? 'Uncaught' : 'Handled'} ${error.runtimeType}'
        '${where == null ? '' : ' in $where'}: $error', 500);
    return {
      'eventTime': DateTime.now().toUtc().toIso8601String(),
      'serviceContext': {'service': service, 'version': version},
      'message': stack == null ? head : '$head\n${_clip('$stack', 8000)}',
      // Dart traces aren't a format Error Reporting parses, so say where.
      'context': {
        'reportLocation': {
          'filePath': at.file,
          'lineNumber': at.line,
          'functionName': at.function,
        },
      },
    };
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max)}…';
}
