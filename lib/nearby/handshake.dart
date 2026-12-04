import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// A device that is "visible nearby": `nearby/{beaconId}` in Firestore.
///
/// The beacon id travels over Bluetooth; everything else is looked up here,
/// so a sender sees a verified account email next to the device name.
class NearbyDevice {
  const NearbyDevice({
    required this.beaconId,
    required this.ownerUid,
    required this.ownerEmail,
    required this.deviceName,
    required this.platform,
    required this.expiresAt,
    this.rssi,
    this.sameAccount = false,
    this.deviceId,
  });

  final String beaconId;
  final String ownerUid;

  /// Checked by the rules against the owner's auth token, so it can't be faked.
  final String ownerEmail;
  final String deviceName;

  /// `android`, `linux` or `web`.
  final String platform;
  final DateTime expiresAt;

  /// Last Bluetooth signal strength (dBm) when seen in a scan.
  final int? rssi;

  /// Signed in to the same account as this device (found without Bluetooth).
  final bool sameAccount;

  /// The install that published the beacon; absent on older beacons.
  final String? deviceId;

  bool get isLive => DateTime.now().isBefore(expiresAt);

  NearbyDevice copyWith({int? rssi, bool? sameAccount}) => NearbyDevice(
        beaconId: beaconId,
        ownerUid: ownerUid,
        ownerEmail: ownerEmail,
        deviceName: deviceName,
        platform: platform,
        expiresAt: expiresAt,
        rssi: rssi ?? this.rssi,
        sameAccount: sameAccount ?? this.sameAccount,
        deviceId: deviceId,
      );

  NearbyDevice withRssi(int value) => copyWith(rssi: value);

  /// Rough distance from [rssi]; the UI turns it into words.
  Proximity get proximity {
    final r = rssi;
    if (r == null) return sameAccount ? Proximity.yourDevice : Proximity.inRange;
    if (r >= -60) return Proximity.veryClose;
    if (r >= -75) return Proximity.close;
    return Proximity.inRange;
  }

  factory NearbyDevice.fromMap(String id, Map<String, dynamic> map) => NearbyDevice(
        beaconId: id,
        ownerUid: map['ownerUid'] as String? ?? '',
        ownerEmail: map['ownerEmail'] as String? ?? '',
        deviceName: map['deviceName'] as String? ?? 'Device',
        platform: map['platform'] as String? ?? '',
        expiresAt: map['expiresAt'] as DateTime? ?? DateTime.now(),
        deviceId: map['deviceId'] as String?,
      );
}

enum Proximity { veryClose, close, inRange, yourDevice }

/// One file of a send request, shown to the receiver before accepting.
class RequestFile {
  const RequestFile({required this.name, required this.type, required this.size});

  /// Longest name kept in the request (the drop keeps the full one).
  static const maxName = 80;

  final String name;

  /// MIME type, e.g. `image/jpeg`.
  final String type;
  final int size;

  Map<String, Object?> toMap() => {
        'name': name.length > maxName ? name.substring(0, maxName) : name,
        'type': type.length > 60 ? type.substring(0, 60) : type,
        'size': size,
      };

  factory RequestFile.fromMap(Map<String, dynamic> map) => RequestFile(
        name: map['name'] as String? ?? '',
        type: map['type'] as String? ?? '',
        size: (map['size'] as num?)?.toInt() ?? 0,
      );
}

enum HandshakeStatus { pending, accepted, declined, delivered, cancelled }

/// A send request from one device to a visible one: `handshakes/{id}`.
///
/// Lifecycle: sender creates it `pending` → receiver `accepted` or
/// `declined` → sender uploads a private burn-after-read drop and sets
/// `delivered` with its code → receiver opens the drop. Either side can
/// `cancel`. Rules in firestore.rules enforce who may make each move.
class Handshake {
  const Handshake({
    required this.id,
    required this.beaconId,
    required this.fromUid,
    required this.fromEmail,
    required this.fromName,
    required this.toUid,
    required this.nonce,
    required this.fileCount,
    required this.totalBytes,
    required this.hasText,
    required this.status,
    required this.dropCode,
    required this.expiresAt,
    this.files = const [],
  });

  final String id;
  final String beaconId;
  final String fromUid;
  final String fromEmail;
  final String fromName;
  final String toUid;
  final String nonce;
  final int fileCount;
  final int totalBytes;
  final bool hasText;
  final HandshakeStatus status;

  /// The drop code, set when [status] is [HandshakeStatus.delivered].
  final String dropCode;
  final DateTime expiresAt;

  /// Name, type and size of each file (older senders leave it empty).
  final List<RequestFile> files;

  bool get isExpired => !DateTime.now().isBefore(expiresAt);

  /// 4-digit code both screens show, derived from this request. The people
  /// holding the devices compare it before the receiver accepts, so a request
  /// from a different device (or someone else in range) is easy to spot.
  String get verificationCode => verificationCodeFor(beaconId, nonce);

  static String verificationCodeFor(String beaconId, String nonce) {
    final digest = sha256.convert(utf8.encode('burner-handshake:$beaconId:$nonce')).bytes;
    final n = ((digest[0] << 24) | (digest[1] << 16) | (digest[2] << 8) | digest[3]) & 0x7fffffff;
    return (n % 10000).toString().padLeft(4, '0');
  }

  static final Random _random = Random.secure();

  static String newNonce([Random? random]) {
    final r = random ?? _random;
    return [for (var i = 0; i < 8; i++) r.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
  }

  static String newId([Random? random]) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final r = random ?? _random;
    return List.generate(20, (_) => chars[r.nextInt(chars.length)]).join();
  }

  factory Handshake.fromMap(String id, Map<String, dynamic> map) {
    int n(String k) => (map[k] as num?)?.toInt() ?? 0;
    return Handshake(
      id: id,
      beaconId: map['beaconId'] as String? ?? '',
      fromUid: map['fromUid'] as String? ?? '',
      fromEmail: map['fromEmail'] as String? ?? '',
      fromName: map['fromName'] as String? ?? 'Device',
      toUid: map['toUid'] as String? ?? '',
      nonce: map['nonce'] as String? ?? '',
      fileCount: n('fileCount'),
      totalBytes: n('totalBytes'),
      hasText: map['hasText'] as bool? ?? false,
      status: HandshakeStatus.values.asNameMap()[map['status']] ?? HandshakeStatus.cancelled,
      dropCode: map['dropCode'] as String? ?? '',
      expiresAt: map['expiresAt'] as DateTime? ?? DateTime.now(),
      files: [
        for (final f in map['files'] as List? ?? const [])
          if (f is Map) RequestFile.fromMap(Map<String, dynamic>.from(f)),
      ],
    );
  }
}
