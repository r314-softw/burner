import '../services/auth_service.dart';
import '../services/firebase_exception.dart';
import '../services/firestore_client.dart';
import 'beacon.dart';
import 'handshake.dart';

/// Limits shared with `firestore.rules` (match /nearby, /handshakes).
class NearbyLimits {
  const NearbyLimits._();

  /// How long a device stays visible per tap of "Be visible".
  static const visibleFor = Duration(minutes: 10);

  /// How long a send request waits for the receiver.
  static const requestTtl = Duration(minutes: 3);

  /// TTL of the drop created for a nearby transfer.
  static const dropTtl = Duration(minutes: 10);

  static const maxDeviceName = 40;
}

/// Firestore side of Nearby: beacons (`nearby/{beaconId}`) and send requests
/// (`handshakes/{id}`). Bluetooth only carries the beacon id; this service
/// turns it into a verified device and moves the handshake along.
class NearbyService {
  NearbyService({required this._auth, required this._firestore});

  final AuthService _auth;
  final FirestoreClient _firestore;

  AuthUser get _user {
    final user = _auth.user;
    if (user == null) {
      throw const FirebaseRestException('NOT_SIGNED_IN', 'You are not signed in.');
    }
    return user;
  }

  // ---- Receiver -----------------------------------------------------------

  /// Registers this device as visible under [beaconId] until [expiresAt].
  Future<DateTime> publishBeacon({
    required String beaconId,
    required String deviceName,
    required String platform,
    String? deviceId,
  }) async {
    final user = _user;
    final expiresAt = DateTime.now().add(NearbyLimits.visibleFor);
    await _firestore.commit([
      FirestoreWrite.create(
        _firestore.documentName('nearby/$beaconId'),
        {
          'ownerUid': user.uid,
          'ownerEmail': user.email,
          'deviceName': cleanDeviceName(deviceName),
          'platform': platform,
          'expiresAt': expiresAt,
          // Names the install (one entry per device in Nearby lists), and
          // lets the push function find its FCM token (Android).
          'deviceId': ?deviceId,
        },
        serverTimestamps: const ['createdAt'],
      ),
    ]);
    return expiresAt;
  }

  Future<void> withdrawBeacon(String beaconId) => _firestore.delete('nearby/$beaconId');

  /// Pending requests addressed to this account for [beaconId].
  Future<List<Handshake>> incoming(String beaconId) => incomingFor({beaconId});

  /// Pending requests addressed to this account for any of [beaconIds] (the
  /// current beacon and the one it just replaced).
  Future<List<Handshake>> incomingFor(Set<String> beaconIds) async {
    final docs = await _firestore.whereEqual('handshakes', 'toUid', _user.uid, limit: 50);
    return [
      for (final d in docs)
        if (beaconIds.contains(d.data['beaconId'])) Handshake.fromMap(d.id, d.data),
    ]
        .where((h) => !h.isExpired && h.status != HandshakeStatus.cancelled)
        .toList()
      ..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
  }

  Future<void> respond(Handshake h, {required bool accept}) => _setStatus(
        h.id,
        accept ? HandshakeStatus.accepted : HandshakeStatus.declined,
      );

  // ---- Sender -------------------------------------------------------------

  /// Resolves a beacon id heard over Bluetooth. Null if unknown or expired.
  Future<NearbyDevice?> lookup(String beaconId) async {
    if (!BeaconPayload.idPattern.hasMatch(beaconId)) return null;
    try {
      final doc = await _firestore.get('nearby/$beaconId');
      if (doc == null) return null;
      final device = NearbyDevice.fromMap(doc.id, doc.data);
      return device.isLive ? device : null;
    } on FirebaseRestException catch (e) {
      if (e.isPermissionDenied || e.isNotFound) return null;
      rethrow;
    }
  }

  /// This account's other visible devices: found without Bluetooth, so
  /// Nearby works between your own devices on every platform (web too).
  Future<List<NearbyDevice>> myDevices() async {
    final uid = _user.uid;
    final docs = await _firestore.whereEqual('nearby', 'ownerUid', uid, limit: 20);
    return [
      for (final d in docs)
        NearbyDevice.fromMap(d.id, d.data).copyWith(sameAccount: true),
    ].where((d) => d.isLive).toList();
  }

  /// Uid of the signed-in account, or null.
  String? get currentUid => _auth.user?.uid;

  /// Asks [device] to accept a transfer. Nothing is uploaded yet.
  Future<Handshake> request({
    required NearbyDevice device,
    required String fromName,
    required int fileCount,
    required int totalBytes,
    required bool hasText,
    List<RequestFile> files = const [],
  }) async {
    final user = _user;
    final id = Handshake.newId();
    final nonce = Handshake.newNonce();
    final expiresAt = DateTime.now().add(NearbyLimits.requestTtl);
    final data = <String, Object?>{
      'beaconId': device.beaconId,
      'fromUid': user.uid,
      'fromEmail': user.email,
      'fromName': cleanDeviceName(fromName),
      'toUid': device.ownerUid,
      'nonce': nonce,
      'fileCount': fileCount,
      'totalBytes': totalBytes,
      'hasText': hasText,
      'status': HandshakeStatus.pending.name,
      'dropCode': '',
      'expiresAt': expiresAt,
      if (files.isNotEmpty) 'files': [for (final f in files.take(20)) f.toMap()],
    };
    await _firestore.commit([
      FirestoreWrite.create(
        _firestore.documentName('handshakes/$id'),
        data,
        serverTimestamps: const ['createdAt'],
      ),
    ]);
    return Handshake.fromMap(id, data);
  }

  /// Hands the drop code to the receiver after it accepted.
  Future<void> deliver(Handshake h, String dropCode) => _firestore.commit([
        FirestoreWrite.merge(
          _firestore.documentName('handshakes/${h.id}'),
          data: {'status': HandshakeStatus.delivered.name, 'dropCode': dropCode},
          mustExist: true,
        ),
      ]);

  Future<void> cancel(Handshake h) async {
    try {
      await _setStatus(h.id, HandshakeStatus.cancelled);
    } catch (_) {
      // Already finished or expired; nothing to cancel.
    }
  }

  /// Current state of a handshake (either side). Null if it's gone.
  Future<Handshake?> fetch(String id) async {
    try {
      final doc = await _firestore.get('handshakes/$id');
      return doc == null ? null : Handshake.fromMap(doc.id, doc.data);
    } on FirebaseRestException catch (e) {
      if (e.isPermissionDenied || e.isNotFound) return null;
      rethrow;
    }
  }

  Future<void> _setStatus(String id, HandshakeStatus status) => _firestore.commit([
        FirestoreWrite.merge(
          _firestore.documentName('handshakes/$id'),
          data: {'status': status.name},
          mustExist: true,
        ),
      ]);

  /// Trims and caps a device name to what the rules accept.
  static String cleanDeviceName(String name) {
    final trimmed = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) return 'Peteca device';
    return trimmed.length > NearbyLimits.maxDeviceName
        ? trimmed.substring(0, NearbyLimits.maxDeviceName)
        : trimmed;
  }
}
