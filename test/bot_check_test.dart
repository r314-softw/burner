import 'dart:convert';

import 'package:burner/auth/bot_check.dart';
import 'package:burner/config/firebase_config.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/firebase_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

class FakeSolver implements CaptchaSolver {
  FakeSolver({this.interactive = false, this.fail = false});

  @override
  final bool interactive;
  final bool fail;
  final calls = <String>[];

  @override
  BotClient get client => BotClient.android;

  @override
  Future<String> solve(String siteKey, BotAction action) async {
    calls.add('$siteKey:${action.name}');
    if (fail) throw StateError('no token');
    return 'tok-${calls.length}';
  }
}

String recaptchaConfig(String state) => jsonEncode({
      'recaptchaKey': 'projects/p/keys/SITEKEY123',
      'recaptchaEnforcementState': [
        {'provider': 'EMAIL_PASSWORD_PROVIDER', 'enforcementState': state},
        {'provider': 'PHONE_PROVIDER', 'enforcementState': 'OFF'},
      ],
    });

void main() {
  late String state;
  late List<http.Request> requests;
  late MockClient client;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    state = 'ENFORCE';
    requests = [];
    client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/v2/recaptchaConfig') {
        return http.Response(recaptchaConfig(state), 200);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (state == 'ENFORCE' && body['captchaResponse'] == null && body['captchaResp'] == null) {
        return http.Response(
            jsonEncode({'error': {'message': 'MISSING_RECAPTCHA_TOKEN'}}), 400);
      }
      return http.Response(
        jsonEncode({
          'localId': 'u1',
          'email': 'a@b.c',
          'idToken': 'id',
          'refreshToken': 'r',
          'expiresIn': '3600',
        }),
        200,
      );
    });
  });

  test('asks for the key of its client type and adds the token', () async {
    final solver = FakeSolver();
    final check = BotCheck(config, solver: solver, client: client);
    final fields = await check.fields(BotAction.signIn);
    expect(fields, {
      'captchaResponse': 'tok-1',
      'clientType': 'CLIENT_TYPE_ANDROID',
      'recaptchaVersion': 'RECAPTCHA_ENTERPRISE',
    });
    expect(solver.calls, ['SITEKEY123:signInWithPassword']);
    expect(requests.single.url.queryParameters['clientType'], 'CLIENT_TYPE_ANDROID');
  });

  test('password reset names the token captchaResp', () async {
    final check = BotCheck(config, solver: FakeSolver(), client: client);
    final fields = await check.fields(BotAction.passwordReset);
    expect(fields['captchaResp'], 'tok-1');
    expect(fields.containsKey('captchaResponse'), isFalse);
  });

  test('sends nothing when the check is off or the config fails', () async {
    state = 'OFF';
    final solver = FakeSolver();
    expect(await BotCheck(config, solver: solver, client: client).fields(BotAction.signIn), isEmpty);
    final broken = MockClient((_) async => http.Response('nope', 500));
    expect(await BotCheck(config, solver: solver, client: broken).fields(BotAction.signIn), isEmpty);
    expect(solver.calls, isEmpty);
  });

  test('the desktop browser is only opened when Firebase enforces', () async {
    state = 'AUDIT';
    final solver = FakeSolver(interactive: true);
    final check = BotCheck(config, solver: solver, client: client);
    expect(await check.fields(BotAction.signIn), isEmpty);
    expect(solver.calls, isEmpty);
    expect(await BotCheck(config, solver: FakeSolver(), client: client).fields(BotAction.signIn),
        contains('captchaResponse'));
  });

  test('a failed token fails open in audit, not in enforce', () async {
    state = 'AUDIT';
    expect(
      await BotCheck(config, solver: FakeSolver(fail: true), client: client).fields(BotAction.signUp),
      isEmpty,
    );
    state = 'ENFORCE';
    await expectLater(
      BotCheck(config, solver: FakeSolver(fail: true), client: client).fields(BotAction.signUp),
      throwsA(isA<FirebaseRestException>().having((e) => e.code, 'code', 'RECAPTCHA_FAILED')),
    );
  });

  test('sign-in carries the token', () async {
    final auth = AuthService(
      config,
      client: client,
      botCheck: BotCheck(config, solver: FakeSolver(), client: client),
    );
    await auth.signIn('a@b.c', 'pw');
    expect(auth.isSignedIn, isTrue);
    final body = jsonDecode(requests.last.body) as Map<String, dynamic>;
    expect(body['captchaResponse'], 'tok-1');
    expect(body['password'], 'pw');
  });

  test('a refused token re-reads the config and retries once', () async {
    state = 'OFF';
    final solver = FakeSolver();
    final auth = AuthService(
      config,
      client: client,
      botCheck: BotCheck(config, solver: solver, client: client),
    );
    // Warm the cache while the check is off, then turn it on.
    await auth.sendPasswordReset('a@b.c');
    state = 'ENFORCE';
    await auth.signIn('a@b.c', 'pw');
    expect(auth.isSignedIn, isTrue);
    expect(solver.calls, ['SITEKEY123:signInWithPassword']);
  });
}
