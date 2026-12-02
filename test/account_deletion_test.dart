import 'dart:io';
import 'dart:typed_data';

import 'package:burner/config/firebase_config.dart';
import 'package:burner/nearby/nearby_service.dart';
import 'package:burner/services/account_deletion.dart';
import 'package:burner/services/account_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/storage_client.dart';
import 'package:burner/support/support_service.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_firebase.dart';

const config = FirebaseConfig(apiKey: 'k', projectId: 'p', storageBucket: 'b');

void main() {
  test('deleting the account removes its drops, files, beacons, tickets and profile', () async {
    SharedPreferences.setMockInitialValues({});
    final fake = FakeFirebase();
    final client = fake.clientFor('u1', 'ana@example.com');
    final auth = AuthService(config, client: client);
    await auth.signIn('ana@example.com', 'secret1');
    final firestore = FirestoreClient(config, auth.idToken, client: client);
    final drops = DropService(
      auth: auth,
      firestore: firestore,
      storage: StorageClient(config, auth.idToken, client: client),
      publicFirestore: FirestoreClient.anonymous(config, client: client),
      publicStorage: StorageClient.anonymous(config, client: client),
    );

    // Some data: a profile, a drop with a file, a beacon and a ticket.
    await AccountService(auth: auth, firestore: firestore).acceptTerms();
    final dir = await Directory.systemTemp.createTemp('peteca_delete');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/a.txt')..writeAsBytesSync(Uint8List.fromList([1, 2]));
    await drops.create(DropRequest(files: [XFile(file.path)]));
    await NearbyService(auth: auth, firestore: firestore).publishBeacon(
      beaconId: 'a' * 24,
      deviceName: 'Phone',
      platform: 'android',
    );
    await SupportService(
      auth: auth,
      firestore: firestore,
      platform: 'android',
      appVersion: () async => '1.8.0',
    ).create(category: TicketCategory.other, subject: 's', message: 'm');
    expect(fake.objects, isNotEmpty);

    await AccountDeletion(auth: auth, drops: drops, firestore: firestore).run('secret1');

    expect(fake.docs.keys, isEmpty, reason: 'nothing of the user is left: ${fake.docs.keys}');
    expect(fake.objects, isEmpty, reason: 'files deleted');
    expect(fake.deletedAccounts, ['u1']);
    expect(auth.isSignedIn, isFalse);
  });
}
