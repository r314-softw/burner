import 'dart:convert';

import 'package:burner/config/firebase_config.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/firebase_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

/// Identity Toolkit stand-in: records requests, answers signInWithIdp as
/// [idp] says.
class FakeIdentity {
  FakeIdentity({this.isNewUser = false, this.uid = 'g1', this.alreadyLinked = false});

  bool isNewUser;
  String uid;
  bool alreadyLinked;
  final requests = <(String, Map<String, dynamic>)>[];

  http.Client get client => MockClient((r) async {
        final path = r.url.path.split('/').last;
        final body = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
        requests.add((path, body));
        Map<String, Object?> session(String uid, String email) => {
              'localId': uid,
              'email': email,
              'idToken': 'firebase-$uid',
              'refreshToken': 'refresh-$uid',
              'expiresIn': '3600',
            };
        switch (path) {
          case 'accounts:signUp':
            return http.Response(jsonEncode(session('anon1', '')), 200);
          case 'accounts:signInWithIdp':
            if (alreadyLinked && body.containsKey('idToken')) {
              return http.Response(
                  jsonEncode({'error': {'code': 400, 'message': 'FEDERATED_USER_ID_ALREADY_LINKED'}}), 400);
            }
            final linkedUid = body['idToken'] == 'firebase-anon1' ? 'anon1' : uid;
            return http.Response(
                jsonEncode({...session(linkedUid, 'ana@gmail.com'), 'isNewUser': isNewUser}), 200);
          case 'accounts:delete':
            return http.Response('{}', 200);
        }
        return http.Response('{"error":{"code":404,"message":"NOT_FOUND"}}', 404);
      });
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('signs in an existing account with a Google ID token', () async {
    final idp = FakeIdentity();
    final auth = AuthService(config, client: idp.client);
    await auth.signInWithGoogle('google-token');

    final (path, body) = idp.requests.single;
    expect(path, 'accounts:signInWithIdp');
    expect(body['postBody'], 'id_token=google-token&providerId=google.com');
    expect(body['returnSecureToken'], isTrue);
    expect(auth.user!.uid, 'g1');
    expect(auth.user!.email, 'ana@gmail.com');
    expect(auth.user!.provider, AuthProvider.google);
    expect(await auth.idToken(), 'firebase-g1');
  });

  test('does not create an account while sign-up is closed', () async {
    final idp = FakeIdentity(isNewUser: true);
    final auth = AuthService(config, client: idp.client);
    await expectLater(
      auth.signInWithGoogle('google-token'),
      throwsA(isA<FirebaseRestException>().having((e) => e.code, 'code', 'GOOGLE_NO_ACCOUNT')),
    );
    // The account Firebase just made is removed again.
    expect(idp.requests.last.$1, 'accounts:delete');
    expect(idp.requests.last.$2['idToken'], 'firebase-g1');
    expect(auth.user, isNull);
  });

  test('creates the account when sign-up is open', () async {
    final idp = FakeIdentity(isNewUser: true);
    final auth = AuthService(config, client: idp.client);
    await auth.signInWithGoogle('google-token', allowNew: true);
    expect(auth.user!.uid, 'g1');
  });

  test('a trial keeps its uid when it continues with Google', () async {
    final idp = FakeIdentity(isNewUser: true);
    final auth = AuthService(config, client: idp.client);
    await auth.startTrial();
    await auth.signInWithGoogle('google-token', allowNew: true);
    expect(idp.requests.last.$2['idToken'], 'firebase-anon1');
    expect(auth.user!.uid, 'anon1');
    expect(auth.isTrial, isFalse);
    expect(auth.user!.provider, AuthProvider.google);
  });

  test('a trial whose Google account already exists signs in to that account', () async {
    final idp = FakeIdentity(alreadyLinked: true);
    final auth = AuthService(config, client: idp.client);
    await auth.startTrial();
    await auth.signInWithGoogle('google-token');
    expect(auth.user!.uid, 'g1');
    expect(idp.requests.last.$2.containsKey('idToken'), isFalse);
  });

  test('the provider survives a restart', () async {
    final idp = FakeIdentity();
    await AuthService(config, client: idp.client).signInWithGoogle('google-token');
    final again = AuthService(config, client: MockClient((r) async => http.Response(
        jsonEncode({'id_token': 't', 'refresh_token': 'r', 'expires_in': '3600'}), 200)));
    await again.restore();
    expect(again.user!.provider, AuthProvider.google);
  });

  test('re-authenticating with Google must be the same account', () async {
    final idp = FakeIdentity();
    final auth = AuthService(config, client: idp.client);
    await auth.signInWithGoogle('google-token');
    await auth.reauthenticateWithGoogle('google-token'); // same uid: fine
    idp.uid = 'someoneElse';
    await expectLater(
      auth.reauthenticateWithGoogle('other-token'),
      throwsA(isA<FirebaseRestException>().having((e) => e.code, 'code', 'GOOGLE_OTHER_ACCOUNT')),
    );
    expect(auth.user!.uid, 'g1', reason: 'still signed in as before');
  });
}
