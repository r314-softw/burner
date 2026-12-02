import 'dart:async';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/firebase_exception.dart';
import '../services/firestore_client.dart';
import 'push_channel.dart';

/// Registers this device for pushed Nearby requests.
///
/// The FCM token goes to `pushTokens/{deviceId}` (owner-only, see
/// firestore.rules) and the beacon carries the `deviceId`, so the
/// `pushNearbyRequest` function (functions/index.js) can push a request to
/// exactly the device it was sent to. Push is a second path next to polling:
/// whichever brings a request first shows it.
class PushService {
  PushService({
    required this._auth,
    required this._firestore,
    required this.channel,
    Random? random,
  }) : _random = random ?? Random.secure();

  final AuthService _auth;
  final FirestoreClient _firestore;
  final PushChannel channel;
  final Random _random;

  static const _prefsKey = 'burner.push.deviceId';

  String? _deviceId;
  String? _registeredToken;
  StreamSubscription<String>? _tokenSub;

  /// This device's push id once its token is stored; null otherwise (no
  /// push on this platform, offline, or not registered yet).
  String? get deviceId => _registeredToken == null ? null : _deviceId;

  /// Requests pushed while the app runs, and push notification taps.
  Stream<PushRequest> get requests => channel.requests;

  Future<PushRequest?> takeInitial() => channel.takeInitial();

  /// Stores the current token, and keeps it current. Safe to call again.
  Future<void> register() async {
    _tokenSub ??= channel.tokens.listen(_store);
    final token = await channel.token();
    if (token != null && token.isNotEmpty) await _store(token);
  }

  /// Forgets this device before signing out, so the old account's requests
  /// stop arriving here.
  Future<void> unregister() async {
    final id = _deviceId;
    _registeredToken = null;
    if (id == null) return;
    try {
      await _firestore.delete('pushTokens/$id');
    } catch (_) {}
  }

  Future<void> _store(String token) async {
    if (_auth.user == null) return;
    for (var attempt = 0; attempt < 2; attempt++) {
      final id = await _loadDeviceId(fresh: attempt > 0);
      try {
        await _firestore.commit([
          FirestoreWrite.merge(
            _firestore.documentName('pushTokens/$id'),
            data: {
              'ownerUid': _auth.user!.uid,
              'token': token,
              'platform': 'android',
            },
            serverTimestamps: const ['updatedAt'],
          ),
        ]);
        _registeredToken = token;
        return;
      } on FirebaseRestException catch (e) {
        // The id belongs to another account that used this device: take a
        // new one.
        if (!e.isPermissionDenied) return;
      } catch (_) {
        return; // offline: try again next start
      }
    }
  }

  Future<String> _loadDeviceId({bool fresh = false}) async {
    final prefs = await SharedPreferences.getInstance();
    var id = fresh ? null : (_deviceId ?? prefs.getString(_prefsKey));
    if (id == null || !RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(id)) {
      const chars =
          'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
      id = List.generate(
        20,
        (_) => chars[_random.nextInt(chars.length)],
      ).join();
      await prefs.setString(_prefsKey, id);
    }
    return _deviceId = id;
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
  }
}
