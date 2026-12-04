import 'dart:convert';
import 'dart:io';

import 'package:burner/auth/google_sign_in_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('PKCE challenge matches the RFC 7636 example', () {
    expect(DesktopGoogleSignIn.challenge('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
  });

  test('desktop: browser → loopback → code exchanged for the ID token', () async {
    late Map<String, String> exchanged;
    late DesktopGoogleSignIn google;
    google = DesktopGoogleSignIn(
      clientId: 'desk.apps.googleusercontent.com',
      clientSecret: 'shh',
      donePage: Uri.parse('https://example.web.app/google.html'),
      client: MockClient((r) async {
        exchanged = r.bodyFields;
        return http.Response(jsonEncode({'id_token': 'google-id-token'}), 200);
      }),
      // Plays the browser: Google redirects back with a code.
      launch: (url) async {
        final q = url.queryParameters;
        expect(url.host, 'accounts.google.com');
        expect(q['client_id'], 'desk.apps.googleusercontent.com');
        expect(q['code_challenge_method'], 'S256');
        expect(q['scope'], 'openid email profile');
        final back = Uri.parse(q['redirect_uri']!).replace(
            queryParameters: {'code': 'the-code', 'state': q['state']!});
        final c = HttpClient()..autoUncompress = false;
        final req = await c.getUrl(back);
        req.followRedirects = false;
        final res = await req.close();
        expect(res.statusCode, HttpStatus.found);
        expect(res.headers.value('location'), 'https://example.web.app/google.html?done=1');
        c.close();
        return true;
      },
    );
    expect(await google.signIn(), 'google-id-token');
    expect(exchanged['code'], 'the-code');
    expect(exchanged['grant_type'], 'authorization_code');
    expect(exchanged['client_secret'], 'shh');
    expect(exchanged['code_verifier'], hasLength(64));
    expect(exchanged['redirect_uri'], startsWith('http://127.0.0.1:'));
  });

  test('desktop: a refused consent returns null, nothing exchanged', () async {
    var calls = 0;
    final google = DesktopGoogleSignIn(
      clientId: 'c',
      clientSecret: 's',
      donePage: Uri.parse('https://example.web.app/google.html'),
      client: MockClient((r) async {
        calls++;
        return http.Response('{}', 400);
      }),
      launch: (url) async {
        final q = url.queryParameters;
        final back = Uri.parse(q['redirect_uri']!).replace(
            queryParameters: {'error': 'access_denied', 'state': q['state']!});
        final c = HttpClient();
        final req = await c.getUrl(back);
        req.followRedirects = false;
        await (await req.close()).drain<void>();
        c.close();
        return true;
      },
    );
    expect(await google.signIn(), isNull);
    expect(calls, 0);
  });
}
