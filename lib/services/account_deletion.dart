import 'auth_service.dart';
import 'drop_service.dart';
import 'firestore_client.dart';
import 'send_draft.dart';

/// "Delete my account": removes everything the user owns, then the account.
///
/// Order matters: data first, while the rules still recognise the user.
/// Removed: drops and their files, Nearby beacons, support tickets, push
/// tokens, the
/// `users/{uid}` profile, and finally the Firebase Auth account. Local
/// Send drafts on this device go too. Handshakes
/// expire on their own (TTL), and stray uploads are removed by the bucket
/// lifecycle rule.
class AccountDeletion {
  AccountDeletion({
    required this.auth,
    required this.drops,
    required this.firestore,
  });

  final AuthService auth;
  final DropService drops;
  final FirestoreClient firestore;

  /// Confirms with the password (email accounts).
  Future<void> run(String password) => _run(() => auth.reauthenticate(password));

  /// Confirms with a fresh Google sign-in (Google accounts).
  Future<void> runWithGoogle(String googleIdToken) =>
      _run(() => auth.reauthenticateWithGoogle(googleIdToken));

  Future<void> _run(Future<void> Function() reauthenticate) async {
    await reauthenticate();
    final uid = auth.user!.uid;

    // myDrops returns up to 100 at a time; keep going until none are left.
    for (var round = 0; round < 50; round++) {
      final mine = await drops.myDrops();
      if (mine.isEmpty) break;
      for (final drop in mine) {
        await drops.delete(drop);
      }
    }
    for (final (collection, field) in const [
      ('nearby', 'ownerUid'),
      ('tickets', 'uid'),
      ('pushTokens', 'ownerUid'),
    ]) {
      for (final doc in await firestore.whereEqual(collection, field, uid, limit: 100)) {
        await firestore.delete('$collection/${doc.id}');
      }
    }
    await firestore.delete('users/$uid');
    await auth.deleteAccount();
    await SendDraft.clearAll();
  }
}
