import 'dart:convert';

import 'package:burner/telemetry/analytics_client.dart';
import 'package:burner/telemetry/error_reporter.dart';
import 'package:burner/telemetry/telemetry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<http.Request> sent;
  late MockClient client;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sent = [];
    client = MockClient((r) async {
      sent.add(r);
      return http.Response('', 204);
    });
  });

  AnalyticsClient analytics({DateTime Function()? now}) => AnalyticsClient(
        measurementId: 'G-TEST',
        apiSecret: 'secret',
        client: client,
        flushEvery: const Duration(hours: 1),
        now: now,
      );

  Map<String, dynamic> body(http.Request r) => jsonDecode(r.body) as Map<String, dynamic>;

  group('AnalyticsClient', () {
    test('sends a Measurement Protocol batch as a CORS-simple request', () async {
      final a = analytics()..bind('123.456')..setUserProperty('platform', 'linux');
      a.log(const AnalyticsEvent('drop_create', {'files': 2}));
      await a.flush();

      final r = sent.single;
      expect(r.url.host, 'www.google-analytics.com');
      expect(r.url.queryParameters, {'measurement_id': 'G-TEST', 'api_secret': 'secret'});
      expect(r.headers['content-type'], startsWith('text/plain'));
      final b = body(r);
      expect(b['client_id'], '123.456');
      expect(b['user_properties'], {'platform': {'value': 'linux'}});
      final params = (b['events'] as List).single['params'] as Map;
      expect(params['files'], 2);
      expect(params['engagement_time_msec'], 100);
      expect(params['session_id'], isNotEmpty);
      a.dispose();
    });

    test('waits for the install id before sending', () async {
      final a = analytics()..log(const AnalyticsEvent('app_start'));
      await a.flush();
      expect(sent, isEmpty);
      a.bind('1.2');
      await a.flush();
      expect(sent, hasLength(1));
      a.dispose();
    });

    test('splits into batches of 25', () async {
      final a = analytics()..bind('1.2');
      for (var i = 0; i < 30; i++) {
        a.log(AnalyticsEvent('e$i'));
      }
      await a.flush();
      expect([for (final r in sent) (body(r)['events'] as List).length], [25, 5]);
      a.dispose();
    });

    test('starts a new session after 30 idle minutes', () async {
      var now = DateTime(2026, 12, 3, 10);
      final a = analytics(now: () => now)..bind('1.2');
      a.log(const AnalyticsEvent('a'));
      now = now.add(const Duration(minutes: 10));
      a.log(const AnalyticsEvent('b'));
      now = now.add(const Duration(minutes: 31));
      a.log(const AnalyticsEvent('c'));
      await a.flush();
      final ids = [
        for (final e in body(sent.single)['events'] as List) (e['params'] as Map)['session_id'],
      ];
      expect(ids[0], ids[1]);
      expect(ids[2], isNot(ids[1]));
      a.dispose();
    });
  });

  group('StackLocation', () {
    test('picks the first frame of our own code on the VM', () {
      final trace = StackTrace.fromString('''
#0      _HttpClient.send (dart:_http/http_impl.dart:100:5)
#1      DropService.create (package:burner/services/drop_service.dart:212:9)
#2      main (package:burner/main.dart:10:3)''');
      final at = StackLocation.parse(trace);
      expect(at.file, 'package:burner/services/drop_service.dart');
      expect(at.line, 212);
      expect(at.function, 'DropService.create');
    });

    test('reads web (dart2js/ddc) frames', () {
      final trace = StackTrace.fromString('''
dart-sdk/lib/async/zone.dart 1450:47  _rootRun
packages/burner/ui/send_page.dart 168:7  _send''');
      final at = StackLocation.parse(trace);
      expect(at.file, 'packages/burner/ui/send_page.dart');
      expect(at.line, 168);
      expect(at.function, '_send');
    });

    test('falls back to unknown', () {
      expect(StackLocation.parse(null), StackLocation.unknown);
      expect(StackLocation.parse(StackTrace.fromString('garbage')).line, 0);
    });
  });

  group('ErrorReporter', () {
    ErrorReporter reporter() =>
        ErrorReporter(projectId: 'p', apiKey: 'k', client: client, maxPerRun: 3);

    test('reports to Error Reporting with a location', () async {
      final trace = StackTrace.fromString(
          '#0      Foo.bar (package:burner/foo.dart:7:1)');
      await reporter().report(StateError('boom'), trace,
          service: 'peteca-linux', version: '1.10.0', fatal: true);
      final r = sent.single;
      expect(r.url.path, '/v1beta1/projects/p/events:report');
      expect(r.url.queryParameters['key'], 'k');
      final b = body(r);
      expect(b['serviceContext'], {'service': 'peteca-linux', 'version': '1.10.0'});
      expect(b['message'], startsWith('Uncaught StateError: Bad state: boom'));
      expect(b['context']['reportLocation'],
          {'filePath': 'package:burner/foo.dart', 'lineNumber': 7, 'functionName': 'Foo.bar'});
    });

    test('sends each error once and caps a run', () async {
      final r = reporter();
      for (var i = 0; i < 3; i++) {
        await r.report(StateError('same'), null, service: 's', version: 'v', where: 'a');
      }
      for (final w in ['b', 'c', 'd', 'e']) {
        await r.report(StateError('x'), null, service: 's', version: 'v', where: w);
      }
      expect(sent, hasLength(3));
    });
  });

  group('Telemetry', () {
    Telemetry telemetry({bool Function(Object)? ignore}) => Telemetry(
          analytics: analytics(),
          errors: ErrorReporter(projectId: 'p', apiKey: 'k', client: client),
          platform: 'linux',
          version: '1.10.0',
          ignore: ignore ?? (_) => false,
        );

    List<String> eventNames() => [
          for (final r in sent.where((r) => r.url.host == 'www.google-analytics.com'))
            for (final e in body(r)['events'] as List) e['name'] as String,
        ];

    test('the default instance sends nothing', () async {
      Telemetry.instance.event('x');
      Telemetry.instance.error(StateError('x'), null);
      await Telemetry.instance.flush();
      expect(sent, isEmpty);
      expect(Telemetry.instance.available, isFalse);
    });

    test('keeps one anonymous id per install', () async {
      final a = telemetry();
      await a.load();
      a.event('one');
      await a.flush();
      final b = telemetry();
      await b.load();
      b.event('two');
      await b.flush();
      final ids = {for (final r in sent) body(r)['client_id']};
      expect(ids, hasLength(1));
      expect(ids.single, matches(RegExp(r'^\d+\.\d+$')));
    });

    test('web: nothing sent or stored until the cookie choice, then it follows it', () async {
      final t = telemetry();
      await t.load(askFirst: true);
      expect(t.undecided, isTrue);
      expect(t.enabled, isFalse);
      t.event('before');
      t.error(StateError('x'), null);
      await t.flush();
      expect(sent, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('telemetry.clientId'), isNull, reason: 'no analytics id before consent');

      await t.setEnabled(true);
      expect(t.undecided, isFalse);
      t.event('after');
      await t.flush();
      expect(eventNames(), ['cookie_choice', 'after']);
      expect(prefs.getString('telemetry.clientId'), isNotNull);

      final again = telemetry();
      await again.load(askFirst: true);
      expect(again.undecided, isFalse);
      expect(again.enabled, isTrue);
    });

    test('web: "essential only" is remembered and sends nothing', () async {
      final t = telemetry();
      await t.load(askFirst: true);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('telemetry.clientId', '1.2'); // from an older version
      await t.setEnabled(false);
      expect(t.undecided, isFalse);
      expect(prefs.getString('telemetry.clientId'), isNull);
      t.event('x');
      await t.flush();
      expect(sent, isEmpty);
      final again = telemetry();
      await again.load(askFirst: true);
      expect(again.undecided, isFalse);
      expect(again.enabled, isFalse);
    });

    test('a build without analytics never asks', () async {
      final t = Telemetry();
      await t.load(askFirst: true);
      expect(t.undecided, isFalse);
    });

    test('turned off, it stops sending and remembers', () async {
      final t = telemetry();
      await t.load();
      t.event('before');
      await t.setEnabled(false);
      t.event('after');
      t.error(StateError('x'), null);
      await t.flush();
      expect(eventNames(), ['before', 'telemetry_off']);

      final again = telemetry();
      await again.load();
      expect(again.enabled, isFalse);
    });

    test('errors go to both GA4 and Error Reporting; ignored ones nowhere', () async {
      final t = telemetry(ignore: (e) => e is FormatException);
      await t.load();
      t.error(StateError('bug'), null, where: 'send');
      t.error(const FormatException('offline'), null);
      await Future<void>.delayed(Duration.zero);
      await t.flush();
      expect(eventNames(), ['app_exception']);
      expect(sent.where((r) => r.url.host == 'clouderrorreporting.googleapis.com'), hasLength(1));
    });

    test('booleans become 0/1 and nulls are dropped', () async {
      final t = telemetry();
      await t.load();
      t.event('e', {'yes': true, 'no': false, 'gone': null});
      await t.flush();
      final params = (body(sent.single)['events'] as List).single['params'] as Map;
      expect(params['yes'], 1);
      expect(params['no'], 0);
      expect(params.containsKey('gone'), isFalse);
    });

    test('timed records how long it took', () async {
      final t = telemetry();
      await t.load();
      expect(await t.timed('work', () async => 42, params: {'bytes': 3}), 42);
      await t.flush();
      final params = (body(sent.single)['events'] as List).single['params'] as Map;
      expect(params['bytes'], 3);
      expect(params['duration_ms'], isA<int>());
    });
  });
}
