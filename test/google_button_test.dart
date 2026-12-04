import 'package:burner/app.dart';
import 'package:burner/auth/google_sign_in.dart';
import 'package:burner/config/firebase_config.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';
import 'support/fakes.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

class FakeGoogle implements GoogleSignInSource {
  FakeGoogle(this.token);
  final String? token;
  var calls = 0;

  @override
  Future<String?> signIn() async {
    calls++;
    return token;
  }
}

void main() {
  Future<AuthService> pump(WidgetTester tester, GoogleSignInSource? google) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = FakeFirebase().clientFor('g1', 'ana@gmail.com');
    final auth = AuthService(config, client: client);
    await tester.runAsync(auth.restore);
    final x = appExtras(config, auth, client);
    await tester.pumpWidget(BurnerApp(
      config: config,
      auth: auth,
      drops: DropService(
        auth: auth,
        firestore: FirestoreClient(config, auth.idToken, client: client),
        storage: StorageClient(config, auth.idToken, client: client),
        publicFirestore: FirestoreClient.anonymous(config, client: client),
        publicStorage: StorageClient.anonymous(config, client: client),
      ),
      shareIntake: x.shareIntake,
      nearby: x.nearby,
      radio: x.radio,
      identity: x.identity,
      google: google,
    ));
    // Splash → sign-in cross-fade and the form's entrance animations.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return auth;
  }

  testWidgets('no Google button unless Google sign-in is set up', (tester) async {
    await pump(tester, null);
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('Continue with Google signs in', (tester) async {
    final google = FakeGoogle('google-id-token');
    final auth = await pump(tester, google);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    expect(google.calls, 1);
    expect(auth.user?.uid, 'g1');
    expect(auth.user?.provider, AuthProvider.google);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('closing Google\'s picker leaves the user signed out, no error', (tester) async {
    final google = FakeGoogle(null);
    final auth = await pump(tester, google);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pump();
    expect(google.calls, 1);
    expect(auth.user, isNull);
    expect(find.textContaining("didn't work"), findsNothing);
  });
}
