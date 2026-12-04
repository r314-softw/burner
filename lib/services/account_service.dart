import 'package:flutter/foundation.dart';

import 'auth_service.dart';
import 'firestore_client.dart';
import '../telemetry/telemetry.dart';

/// Who is using Peteca, for limits and billing.
///
/// A user can't change their own tier or plan: the payment functions
/// (functions/index.js) or the owner (Firebase console) set
/// `users/{uid}.tier`, `planMb` and `planUntil` (see `firestore.rules`).
enum Tier {
  /// Owner / developer: the biggest drops, no sending window.
  dev,

  /// Default for everyone: small drops and a daily sending window.
  clientFree,

  /// Peteca Premium, while `planUntil` is in the future.
  clientPaid;

  static Tier parse(Object? value) => switch (value) {
    'dev' => Tier.dev,
    'clientPaid' => Tier.clientPaid,
    _ => Tier.clientFree,
  };

  /// Name stored in Firestore.
  String get id => name;
}

/// Usage limits. `storage.rules` and `firestore.rules` mirror
/// [maxDropBytes] (per file and per drop).
class TierPolicy {
  const TierPolicy({
    required this.maxDropBytes,
    this.windowBytes,
    this.window = const Duration(hours: 24),
    this.dropmail = false,
  });

  /// Largest total size of one drop (all its files together).
  final int maxDropBytes;

  /// Total bytes that may be sent per [window]; null means unlimited.
  final int? windowBytes;
  final Duration window;

  /// Can send to their own Dropmail.
  final bool dropmail;

  int get maxDropMb => maxDropBytes ~/ _mb;

  static const _mb = 1024 * 1024;

  static const dev = TierPolicy(maxDropBytes: 250 * _mb, dropmail: true);
  static const clientFree = TierPolicy(
    maxDropBytes: 25 * _mb,
    windowBytes: 100 * _mb,
  );

  /// Peteca Premium with drops up to [dropMb]. The daily window only guards
  /// the running costs (docs/COSTS.md).
  static TierPolicy premium(int dropMb) => TierPolicy(
    maxDropBytes: dropMb * _mb,
    windowBytes: 2048 * _mb,
    dropmail: true,
  );

  /// A paid tier set by hand in the console, without `planMb`.
  static const defaultPlanMb = 250;
}

/// Version of the terms of use. Bump it to ask everybody to accept again.
/// `firestore.rules` mirrors it (`termsVersion`).
class TermsLimits {
  const TermsLimits._();
  static const current = 1;
}

/// Version of the "how your files are handled" consent asked before the
/// first send. `firestore.rules` mirrors it (`acceptsFilesConsent`).
class FilesConsentLimits {
  const FilesConsentLimits._();
  static const current = 1;
}

/// The signed-in user's `users/{uid}` document, as far as limits and terms
/// are concerned.
class AccountProfile {
  const AccountProfile({
    this.tier = Tier.clientFree,
    this.planMb,
    this.planUntil,
    this.termsVersion = 0,
    this.termsAcceptedAt,
    this.filesConsentVersion = 0,
    this.filesConsentAt,
    this.windowStartedAt,
    this.windowBytes = 0,
  });

  final Tier tier;

  /// The bought plan's drop size (MB) and when it ends. Only meaningful for
  /// [Tier.clientPaid]; a paid tier without [planUntil] never ends (set by
  /// hand in the console).
  final int? planMb;
  final DateTime? planUntil;

  final int termsVersion;
  final DateTime? termsAcceptedAt;

  /// Start of the current sending window and bytes sent inside it.
  final DateTime? windowStartedAt;
  final int windowBytes;

  bool get acceptedTerms => termsVersion >= TermsLimits.current;

  /// Agreed to how sent files are handled, and when (server time).
  final int filesConsentVersion;
  final DateTime? filesConsentAt;

  bool get acceptedFilesConsent => filesConsentVersion >= FilesConsentLimits.current;

  /// Premium is active at [now].
  bool premiumAt(DateTime now) =>
      tier == Tier.clientPaid && (planUntil == null || planUntil!.isAfter(now));

  /// The tier in effect at [now]: an expired plan is the free tier.
  Tier tierAt(DateTime now) =>
      tier == Tier.clientPaid && !premiumAt(now) ? Tier.clientFree : tier;

  /// The limits in effect at [now].
  TierPolicy policyAt(DateTime now) => switch (tierAt(now)) {
    Tier.dev => TierPolicy.dev,
    Tier.clientFree => TierPolicy.clientFree,
    Tier.clientPaid => TierPolicy.premium(planMb ?? TierPolicy.defaultPlanMb),
  };

  factory AccountProfile.fromMap(Map<String, dynamic> map) => AccountProfile(
    tier: Tier.parse(map['tier']),
    planMb: (map['planMb'] as num?)?.toInt(),
    planUntil: map['planUntil'] as DateTime?,
    termsVersion: (map['termsVersion'] as num?)?.toInt() ?? 0,
    termsAcceptedAt: map['termsAcceptedAt'] as DateTime?,
    filesConsentVersion: (map['filesConsentVersion'] as num?)?.toInt() ?? 0,
    filesConsentAt: map['filesConsentAt'] as DateTime?,
    windowStartedAt: map['windowStartedAt'] as DateTime?,
    windowBytes: (map['windowBytes'] as num?)?.toInt() ?? 0,
  );

  bool _windowOpen(DateTime now) {
    final start = windowStartedAt;
    return start != null && now.difference(start) < policyAt(now).window;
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
    planMb: planMb,
    planUntil: planUntil,
    termsVersion: termsVersion ?? this.termsVersion,
    termsAcceptedAt: termsAcceptedAt ?? this.termsAcceptedAt,
    filesConsentVersion: filesConsentVersion,
    filesConsentAt: filesConsentAt,
    windowStartedAt: windowStartedAt ?? this.windowStartedAt,
    windowBytes: windowBytes ?? this.windowBytes,
  );
}

/// Reads and updates the current user's profile (`users/{uid}`). Notifies
/// listeners whenever a newly read profile replaces the cached one.
class AccountService extends ChangeNotifier {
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
    Telemetry.instance.setUserProperty('tier', profile.tierAt(now).name);
    notifyListeners();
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

  /// Records that the user agreed to how sent files are handled.
  Future<AccountProfile> acceptFilesConsent() async {
    await _firestore.commit([
      FirestoreWrite.merge(
        _firestore.documentName('users/$_uid'),
        data: {'filesConsentVersion': FilesConsentLimits.current},
        serverTimestamps: const ['filesConsentAt', 'lastActiveAt'],
      ),
    ]);
    return load(refresh: true);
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
