import 'firestore_client.dart';

/// Global switch the owner flips in the Firebase console (`config/app`).
class AppStatus {
  const AppStatus({this.maintenance = false, this.message = ''});

  /// Burner is paused for everybody.
  final bool maintenance;

  /// Optional note shown on the pause screen.
  final String message;

  static const running = AppStatus();

  factory AppStatus.fromMap(Map<String, dynamic> map) => AppStatus(
    maintenance: map['maintenance'] == true,
    message: (map['message'] as String?) ?? '',
  );
}

/// Reads `config/app` without signing in, so the pause screen also works on
/// the sign-in page and for public links.
class AppConfigService {
  AppConfigService(this._firestore);

  final FirestoreClient _firestore;

  /// Fails open: if the document is missing or unreadable (offline, rules
  /// not deployed yet) Burner keeps running.
  Future<AppStatus> fetch() async {
    try {
      final doc = await _firestore.get('config/app');
      return doc == null ? AppStatus.running : AppStatus.fromMap(doc.data);
    } catch (_) {
      return AppStatus.running;
    }
  }
}
