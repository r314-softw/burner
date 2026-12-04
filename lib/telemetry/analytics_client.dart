import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One analytics event: a GA4 name and flat parameters.
class AnalyticsEvent {
  const AnalyticsEvent(this.name, [this.params = const {}]);

  final String name;
  final Map<String, Object> params;
}

/// Sends events to GA4 with the Measurement Protocol, over plain HTTP, so it
/// works on Linux, web and Android alike (no Firebase SDK).
///
/// Events are batched (up to [maxBatch], GA4's limit per request) and sent
/// every [flushEvery]. Failures are dropped: analytics must never get in the
/// way of the app.
class AnalyticsClient {
  AnalyticsClient({
    required this.measurementId,
    required this.apiSecret,
    http.Client? client,
    this.flushEvery = const Duration(seconds: 10),
    DateTime Function()? now,
  })  : _http = client ?? http.Client(),
        _now = now ?? DateTime.now;

  static const maxBatch = 25;

  /// GA4 starts a new session after 30 minutes without events.
  static const sessionTimeout = Duration(minutes: 30);

  final String measurementId;
  final String apiSecret;
  final Duration flushEvery;
  final http.Client _http;
  final DateTime Function() _now;

  final _queue = <AnalyticsEvent>[];
  final _userProperties = <String, Object>{};
  Timer? _timer;
  int? _sessionId;
  DateTime? _lastEvent;

  Uri get _endpoint => Uri.https('www.google-analytics.com', '/mp/collect', {
        'measurement_id': measurementId,
        'api_secret': apiSecret,
      });

  void setUserProperty(String name, Object value) => _userProperties[name] = value;

  void log(AnalyticsEvent event) {
    final now = _now();
    final last = _lastEvent;
    if (_sessionId == null || last == null || now.difference(last) > sessionTimeout) {
      _sessionId = now.millisecondsSinceEpoch ~/ 1000;
    }
    _lastEvent = now;
    _queue.add(AnalyticsEvent(event.name, {
      ...event.params,
      // Without these GA4 counts no sessions or engaged users.
      'session_id': '$_sessionId',
      'engagement_time_msec': 100,
    }));
    if (_queue.length >= maxBatch) {
      unawaited(flush());
    } else {
      _timer ??= Timer(flushEvery, flush);
    }
  }

  /// Sends everything queued. Waits for [bind] before sending anything.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final id = _clientId;
    if (id == null) return;
    while (_queue.isNotEmpty) {
      final batch = _queue.take(maxBatch).toList();
      _queue.removeRange(0, batch.length);
      try {
        // A text/plain body keeps it a "simple" request on web: the endpoint
        // allows CORS but answers no preflight.
        await _http.post(_endpoint, body: jsonEncode(payload(id, batch)));
      } catch (_) {}
    }
  }

  String? _clientId;

  /// The anonymous install id every event is sent with.
  void bind(String clientId) {
    _clientId = clientId;
    if (_queue.isNotEmpty) _timer ??= Timer(flushEvery, flush);
  }

  Map<String, Object> payload(String clientId, List<AnalyticsEvent> events) => {
        'client_id': clientId,
        if (_userProperties.isNotEmpty)
          'user_properties': {
            for (final e in _userProperties.entries) e.key: {'value': e.value},
          },
        'events': [
          for (final e in events) {'name': e.name, 'params': e.params},
        ],
      };

  /// Drops anything not sent yet (the user turned analytics off).
  void discard() {
    _timer?.cancel();
    _timer = null;
    _queue.clear();
  }

  void dispose() => discard();
}
