import 'package:burner/auth/trial_identity.dart';
import 'package:burner/config/firebase_config.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

void main() {
  late FakeFirebase fake;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// A trial on device [device] (its fingerprint source).
  Future<(AuthService, DropService)> trial(String uid, {String device = 'machine-a'}) async {
    final client = fake.clientFor(uid, '');
    final auth = AuthService(config, client: client);
    await auth.startTrial();
    final drops = DropService(
      auth: auth,
      firestore: FirestoreClient(config, auth.idToken, client: client),
      storage: StorageClient(config, auth.idToken, client: client),
      publicFirestore: FirestoreClient.anonymous(config, client: client),
      publicStorage: StorageClient.anonymous(config, client: client),
      trial: TrialIdentity(source: () async => device),
    );
    return (auth, drops);
  }

  setUp(() => fake = FakeFirebase());

  test('a trial is an anonymous session that survives a restart', () async {
    final (auth, _) = await trial('t1');
    expect(auth.isTrial, isTrue);
    expect(auth.user!.email, '');
    final again = AuthService(config, client: fake.clientFor('t1', ''));
    await again.restore();
    expect(again.isTrial, isTrue);
    expect(again.user!.uid, 't1');
  });

  test('three sends, then the trial is used up', () async {
    final (_, drops) = await trial('t1');
    expect(await drops.trialRemaining(), TrialLimits.maxSends);
    for (var i = 0; i < TrialLimits.maxSends; i++) {
      final drop = await drops.create(DropRequest(text: 'try $i'));
      final doc = fake.docs['drops/${drop.code}']!;
      expect(doc['trialId']!['stringValue'], matches(RegExp(r'^[0-9a-f]{64}$')));
    }
    expect(drops.trialLeft.value, 0);
    await expectLater(
      drops.create(const DropRequest(text: 'one more')),
      throwsA(isA<DropValidationException>()
          .having((e) => e.problem, 'problem', DropProblem.trialUsedUp)),
    );
  });

  test('a new trial on the same device does not start over', () async {
    final (_, first) = await trial('t1');
    for (var i = 0; i < 2; i++) {
      await first.create(DropRequest(text: 'try $i'));
    }
    final (_, second) = await trial('t2');
    expect(await second.trialRemaining(), 1);
    final (_, otherDevice) = await trial('t3', device: 'machine-b');
    expect(await otherDevice.trialRemaining(), 3);
  });

  test('trials cannot make public links', () async {
    final (_, drops) = await trial('t1');
    await expectLater(
      drops.create(const DropRequest(text: 'x', isPublic: true)),
      throwsA(isA<DropValidationException>()
          .having((e) => e.problem, 'problem', DropProblem.trialNeedsAccount)),
    );
  });

  test('creating an account keeps the uid and ends the trial limits', () async {
    final (auth, drops) = await trial('t1');
    for (var i = 0; i < 3; i++) {
      await drops.create(DropRequest(text: 'try $i'));
    }
    await auth.signUp('new@b.c', 'secret1');
    expect(fake.upgradedAccounts, ['t1']);
    expect(auth.isTrial, isFalse);
    expect(auth.user!.uid, 't1');
    expect(auth.user!.email, 'new@b.c');
    final drop = await drops.create(const DropRequest(text: 'now unlimited'));
    expect(fake.docs['drops/${drop.code}']!.containsKey('trialId'), isFalse);
  });

  test('account drops never carry a trial id', () async {
    final client = fake.clientFor('u1', 'a@b.c');
    final auth = AuthService(config, client: client);
    await auth.signIn('a@b.c', 'secret1');
    final drops = DropService(
      auth: auth,
      firestore: FirestoreClient(config, auth.idToken, client: client),
      storage: StorageClient(config, auth.idToken, client: client),
      publicFirestore: FirestoreClient.anonymous(config, client: client),
      publicStorage: StorageClient.anonymous(config, client: client),
    );
    final drop = await drops.create(const DropRequest(text: 'x'));
    expect(fake.docs['drops/${drop.code}']!.containsKey('trialId'), isFalse);
  });

  test('the device id is a stable hash, with a stored fallback', () async {
    final a = await TrialIdentity(source: () async => 'linux:abc').id();
    expect(a, await TrialIdentity(source: () async => 'linux:abc').id());
    expect(a, isNot(await TrialIdentity(source: () async => 'linux:abd').id()));
    final f1 = await TrialIdentity(source: () async => null).id();
    expect(f1, await TrialIdentity(source: () async => null).id());
    expect(f1, matches(RegExp(r'^[0-9a-f]{64}$')));
  });
}
