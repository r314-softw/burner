import 'auth_service.dart';
import 'firestore_client.dart';
import '../telemetry/telemetry.dart';

/// Who is using Peteca, for limits and (later) billing.
///
/// There is no backend, so a user can't change their own tier: the owner sets
/// `users/{uid}.tier` in the Firebase console (see `firestore.rules`).
enum Tier {
  /// Owner / developer: no usage limits beyond the hard storage limits.
  dev,

  /// Default for everyone: limited size per file and per rolling window.
  clientFree,

  /// Placeholder for a future paid plan.
  clientPaid;

  static Tier parse(Object? value) => switch (value) {
    'dev' => Tier.dev,
    'clientPaid' => Tier.clientPaid,
    _ => Tier.clientFree,
  };

  /// Name stored in Firestore.
  String get id => name;

  TierPolicy get policy => switch (this) {
    Tier.dev => TierPolicy.dev,
    Tier.clientFree => TierPolicy.clientFree,
    Tier.clientPaid => TierPolicy.clientPaid,
  };
}

/// Usage limits of a [Tier]. `storage.rules` mirrors [maxFileBytes].
class TierPolicy {
  const TierPolicy({
    required this.maxFileBytes,
    this.windowBytes,
    this.window = const Duration(hours: 24),
  });

  /// Largest single file.
  final int maxFileBytes;

  /// Total bytes that may be sent per [window]; null means unlimited.
  final int? windowBytes;
  final Duration window;

  static const _mb = 1024 * 1024;

  static const dev = TierPolicy(maxFileBytes: 100 * _mb);
  static const clientFree = TierPolicy(
    maxFileBytes: 25 * _mb,
    windowBytes: 100 * _mb,
  );
  // Scratch values until paid plans are designed.
  static const clientPaid = TierPolicy(
    maxFileBytes: 100 * _mb,
    windowBytes: 2048 * _mb,
  );
}

/// Version of the terms of use. Bump it to ask everybody to accept again.
/// `firestore.rules` mirrors it (`termsVersion`).
class TermsLimits {
  const TermsLimits._();
  static const current = 1;
}

/// The signed-in user's `users/{uid}` document, as far as limits and terms
/// are concerned.
class AccountProfile {
  const AccountProfile({
    this.tier = Tier.clientFree,
    this.termsVersion = 0,
    this.termsAcceptedAt,
    this.windowStartedAt,
    this.windowBytes = 0,
  });

  final Tier tier;
  final int termsVersion;
  final DateTime? termsAcceptedAt;

  /// Start of the current sending window and bytes sent inside it.
  final DateTime? windowStartedAt;
  final int windowBytes;

  bool get acceptedTerms => termsVersion >= TermsLimits.current;

  factory AccountProfile.fromMap(Map<String, dynamic> map) => AccountProfile(
    tier: Tier.parse(map['tier']),
    termsVersion: (map['termsVersion'] as num?)?.toInt() ?? 0,
    termsAcceptedAt: map['termsAcceptedAt'] as DateTime?,
    windowStartedAt: map['windowStartedAt'] as DateTime?,
    windowBytes: (map['windowBytes'] as num?)?.toInt() ?? 0,
  );

  bool _windowOpen(DateTime now) {
    final start = windowStartedAt;
    return start != null && now.difference(start) < tier.policy.window;
  }

  /// Bytes already sent in the current window (0 once it has elapsed).
  int usedInWindow(DateTime now) => _windowOpen(now) ? windowBytes : 0;

  /// The window after sending [bytes] more at [now].
  ({DateTime start, int bytes}) afterSending(int bytes, DateTime now) => (
    start: _windowOpen(now) ? windowStartedAt! : now,
    bytes: usedInWindow(now) + bytes,
  );

  AccountProfile copyWith({
    int? termsVersion,
    DateTime? termsAcceptedAt,
    DateTime? windowStartedAt,
    int? windowBytes,
  }) => AccountProfile(
    tier: tier,
    termsVersion: termsVersion ?? this.termsVersion,
    termsAcceptedAt: termsAcceptedAt ?? this.termsAcceptedAt,
    windowStartedAt: windowStartedAt ?? this.windowStartedAt,
    windowBytes: windowBytes ?? this.windowBytes,
  );
}

/// Reads and updates the current user's profile (`users/{uid}`).
class AccountService {
  AccountService({
    required this._auth,
    required this._firestore,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AuthService _auth;
  final FirestoreClient _firestore;
  final DateTime Function() _clock;

  String? _cachedUid;
  AccountProfile? _cached;

  String get _uid => _auth.user!.uid;

  /// The profile last loaded for the signed-in user, if any (no network).
  AccountProfile? get cached =>
      _cachedUid == _auth.user?.uid ? _cached : null;

  /// The profile, cached per user. Pass [refresh] to read it again.
  Future<AccountProfile> load({bool refresh = false}) async {
    final uid = _uid;
    if (!refresh && _cachedUid == uid && _cached != null) return _cached!;
    final doc = await _firestore.get('users/$uid');
    _cachedUid = uid;
    final profile = _cached = doc == null
        ? const AccountProfile()
        : AccountProfile.fromMap(doc.data);
    Telemetry.instance.setUserProperty('tier', profile.tier.name);
    return profile;
  }

  /// Records that the user accepted the current terms (version + time).
  Future<AccountProfile> acceptTerms() async {
    final uid = _uid;
    await _firestore.commit([
      FirestoreWrite.merge(
        _firestore.documentName('users/$uid'),
        data: {'termsVersion': TermsLimits.current},
        serverTimestamps: const ['termsAcceptedAt', 'lastActiveAt'],
      ),
    ]);
    final profile = await load(refresh: true);
    return profile;
  }

  /// Remembers a finished send in the local cache (the commit already wrote
  /// the window to Firestore).
  void noteSent(DateTime start, int bytes) {
    final profile = _cached;
    if (profile == null) return;
    _cached = profile.copyWith(windowStartedAt: start, windowBytes: bytes);
  }

  DateTime get now => _clock();
}
