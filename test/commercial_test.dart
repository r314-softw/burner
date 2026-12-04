import 'dart:io';
import 'dart:typed_data';

import 'package:burner/config/firebase_config.dart';
import 'package:burner/services/account_service.dart';
import 'package:burner/services/app_config_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');
const mb = 1024 * 1024;

void main() {
  late FakeFirebase fake;
  late AuthService auth;
  late AccountService account;
  late DropService drops;
  late DateTime now;
  late Directory dir;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fake = FakeFirebase();
    now = DateTime.utc(2026, 12, 1, 12);
    final client = fake.clientFor('u1', 'a@b.c');
    auth = AuthService(config, client: client);
    final firestore = FirestoreClient(config, auth.idToken, client: client);
    account = AccountService(
      auth: auth,
      firestore: firestore,
      clock: () => now,
    );
    drops = DropService(
      auth: auth,
      account: account,
      firestore: firestore,
      storage: StorageClient(config, auth.idToken, client: client),
      publicFirestore: FirestoreClient.anonymous(config, client: client),
      publicStorage: StorageClient.anonymous(config, client: client),
    );
    await auth.signIn('a@b.c', 'secret1');
    dir = await Directory.systemTemp.createTemp('burner_commercial');
    addTearDown(() => dir.delete(recursive: true));
  });

  XFile file(String name, int bytes) {
    final f = File('${dir.path}/$name')..writeAsBytesSync(Uint8List(bytes));
    return XFile(f.path);
  }

  Future<DropValidationException> failure(DropRequest request) async {
    try {
      await drops.create(request);
    } on DropValidationException catch (e) {
      return e;
    }
    fail('expected the drop to be rejected');
  }

  void setTier(String tier) {
    fake.docs['users/u1'] = {
      'tier': {'stringValue': tier},
    };
  }

  group('tiers', () {
    test('a user without a tier is clientFree', () async {
      final profile = await account.load();
      expect(profile.tier, Tier.clientFree);
      expect(Tier.parse('nonsense'), Tier.clientFree);
    });

    test('free users cannot send a drop over their size limit', () async {
      // Two files under the limit each, over it together.
      final e = await failure(DropRequest(
        files: [file('a.bin', 13 * mb), file('b.bin', 13 * mb)],
      ));
      expect(e.problem, DropProblem.tierDropTooLarge);
      expect(e.problem.isTierLimit, isTrue);
      expect(e.limitBytes, 25 * mb);
    });

    void setPremium(int planMb, DateTime? until) {
      fake.docs['users/u1'] = {
        'tier': {'stringValue': 'clientPaid'},
        'planMb': {'integerValue': '$planMb'},
        if (until != null) 'planUntil': {'timestampValue': until.toUtc().toIso8601String()},
      };
    }

    test('Premium raises the drop size until the plan ends', () async {
      setPremium(80, now.add(const Duration(days: 90)));
      final drop = await drops.create(DropRequest(
        files: [file('a.bin', 40 * mb), file('b.bin', 39 * mb)],
      ));
      expect(drop.files, hasLength(2));
      final profile = await account.load(refresh: true);
      expect(profile.premiumAt(now), isTrue);
      expect(profile.policyAt(now).maxDropMb, 80);
      expect(profile.policyAt(now).dropmail, isTrue);

      final e = await failure(DropRequest(files: [file('c.bin', 81 * mb)]));
      expect(e.problem, DropProblem.tierDropTooLarge);
      expect(e.limitBytes, 80 * mb);
    });

    test('an expired plan is the free tier again', () async {
      setPremium(250, now.subtract(const Duration(minutes: 1)));
      final profile = await account.load(refresh: true);
      expect(profile.tierAt(now), Tier.clientFree);
      expect(profile.policyAt(now).maxDropMb, 25);
      expect(profile.policyAt(now).dropmail, isFalse);
      final e = await failure(DropRequest(files: [file('big.bin', 26 * mb)]));
      expect(e.problem, DropProblem.tierDropTooLarge);
    });

    test('a paid tier set by hand without an end date never ends', () async {
      setTier('clientPaid');
      final profile = await account.load(refresh: true);
      expect(profile.premiumAt(now.add(const Duration(days: 3650))), isTrue);
      expect(profile.policyAt(now).maxDropMb, TierPolicy.defaultPlanMb);
    });

    test('no plan sends more than the hard cap', () async {
      setTier('dev');
      final e = await failure(DropRequest(files: [file('huge.bin', 251 * mb)]));
      expect(e.problem, DropProblem.dropTooLarge);
      expect(e.problem.isTierLimit, isFalse);
    });

    test('dev users are not limited by tier', () async {
      setTier('dev');
      final drop = await drops.create(
        DropRequest(files: [file('big.bin', 26 * mb)]),
      );
      expect(drop.files, hasLength(1));
    });

    test('free users run out of room in the sending window', () async {
      for (var i = 0; i < 4; i++) {
        await drops.create(DropRequest(files: [file('f$i.bin', 25 * mb)]));
      }
      final e = await failure(DropRequest(files: [file('one-more.bin', 1)]));
      expect(e.problem, DropProblem.tierQuotaExceeded);
      expect(e.limitBytes, 100 * mb);
    });

    test('the window resets after 24 hours', () async {
      for (var i = 0; i < 4; i++) {
        await drops.create(DropRequest(files: [file('f$i.bin', 25 * mb)]));
      }
      now = now.add(const Duration(hours: 24));
      final drop = await drops.create(
        DropRequest(files: [file('again.bin', 25 * mb)]),
      );
      expect(drop.files, hasLength(1));
      final stored = await account.load(refresh: true);
      expect(stored.windowBytes, 25 * mb);
    });

    test('text-only drops are always allowed', () async {
      final drop = await drops.create(const DropRequest(text: 'hello'));
      expect(drop.text, 'hello');
    });
  });

  group('terms', () {
    test('are not accepted until the user accepts', () async {
      expect((await account.load()).acceptedTerms, isFalse);
    });

    test('accepting stores the version and a server time', () async {
      final profile = await account.acceptTerms();
      expect(profile.acceptedTerms, isTrue);
      expect(profile.termsVersion, TermsLimits.current);
      expect(profile.termsAcceptedAt, isNotNull);
      expect(fake.docs['users/u1']!['termsVersion'], {'integerValue': '1'});
    });

    test('an older accepted version is not enough', () {
      const old = AccountProfile(termsVersion: 0);
      expect(old.acceptedTerms, isFalse);
    });
  });

  group('maintenance', () {
    test('is off when there is no config document', () async {
      final service = AppConfigService(
        FirestoreClient.anonymous(
          config,
          client: fake.clientFor('u1', 'a@b.c'),
        ),
      );
      expect((await service.fetch()).maintenance, isFalse);
    });

    test('is on when config/app says so, with its message', () async {
      fake.docs['config/app'] = {
        'maintenance': {'booleanValue': true},
        'message': {'stringValue': 'Back at 3pm'},
      };
      final service = AppConfigService(
        FirestoreClient.anonymous(
          config,
          client: fake.clientFor('u1', 'a@b.c'),
        ),
      );
      final status = await service.fetch();
      expect(status.maintenance, isTrue);
      expect(status.message, 'Back at 3pm');
    });
  });
}
