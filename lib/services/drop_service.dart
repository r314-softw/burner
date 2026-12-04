
import 'package:cross_file/cross_file.dart';

import 'package:flutter/foundation.dart';

import '../auth/trial_identity.dart';
import '../models/drop.dart';
import '../util/codes.dart';
import 'account_service.dart';
import 'auth_service.dart';
import 'firebase_exception.dart';
import 'firestore_client.dart';
import 'storage_client.dart';
import '../telemetry/telemetry.dart';

/// Limits shared with `firestore.rules` / `storage.rules`. Keep them in sync.
class DropLimits {
  const DropLimits._();

  /// Hard cap on one drop (all files together): the biggest plan. The
  /// user's own cap is [TierPolicy.maxDropBytes].
  static const maxDropBytes = 250 * 1024 * 1024;
  static const maxFiles = 20;
  static const maxTextChars = 100000;
  static const maxTtl = Duration(days: 7);

  static const ttlOptions = [
    Duration(minutes: 10),
    Duration(hours: 1),
    Duration(hours: 24),
    Duration(days: 7),
  ];
  static const defaultTtl = Duration(hours: 1);

  /// Dropmail items wait this long for the owner's devices.
  static const mailboxTtl = Duration(days: 7);

  /// Longest sending-device name on a Dropmail item (as NearbyLimits).
  static const maxDeviceName = 40;
}

/// What the user wants to send.
class DropRequest {
  const DropRequest({
    this.text = '',
    this.files = const [],
    this.ttl = DropLimits.defaultTtl,
    this.burnAfterRead = false,
    this.isPublic = false,
    this.mailbox = false,
    this.fromDevice,
  });

  final String text;
  final List<XFile> files;
  final Duration ttl;
  final bool burnAfterRead;

  /// Opened from a link without signing in. Always burns on first open.
  final bool isPublic;

  /// To the sender's own Dropmail (Premium) instead of a code: kept for
  /// [DropLimits.mailboxTtl], never public, never burned.
  final bool mailbox;

  /// This device's name, shown on the Dropmail item.
  final String? fromDevice;

  bool get isEmpty => text.trim().isEmpty && files.isEmpty;
}

/// Thrown for input that the rules would reject anyway.
enum DropProblem {
  empty,
  textTooLong,
  tooManyFiles,
  ttlTooLong,

  /// Over [DropLimits.maxDropBytes], which no plan allows.
  dropTooLarge,

  /// The drop is over the total size allowed by the user's plan.
  tierDropTooLarge,

  /// The user's plan has no room left in its sending window.
  tierQuotaExceeded,

  /// Dropmail is a Premium feature.
  dropmailNeedsPremium,

  /// A trial (no account) has used its [TrialLimits.maxSends] sends.
  trialUsedUp,

  /// Public links need an account (not available in a trial).
  trialNeedsAccount;

  /// Limits that a bigger plan would lift (so the UI can offer the paywall).
  bool get isTierLimit =>
      this == tierDropTooLarge || this == tierQuotaExceeded || this == dropmailNeedsPremium;
}

/// Thrown for input that the rules would reject anyway. The UI turns
/// [problem] into a localized sentence; [message] is an English fallback.
class DropValidationException implements Exception {
  const DropValidationException(
    this.problem,
    this.message, {
    this.fileName,
    this.limitBytes,
  });
  final DropProblem problem;
  final String message;

  /// Unused for drop-size problems (kept for callers that show a file).
  final String? fileName;

  /// The size limit (bytes) that was exceeded, for tier problems.
  final int? limitBytes;

  @override
  String toString() => message;
}

/// All drop operations: create, look up, receive, download, delete, and the
/// usage counters in `users/{uid}`.
///
/// There is no backend: every call goes straight to Firestore/Storage with
/// the user's ID token and is authorised by the security rules.
class DropService {
  DropService({
    required this._auth,
    required this._firestore,
    required this._storage,
    required this._publicFirestore,
    required this._publicStorage,
    this._account,
    TrialIdentity? trial,
  }) : _trial = trial ?? TrialIdentity();

  /// Names this device for the trial limit (anonymous accounts only).
  final TrialIdentity _trial;

  /// Sends left in a trial (no account), once known; null otherwise.
  final trialLeft = ValueNotifier<int?>(null);

  final AuthService _auth;
  final FirestoreClient _firestore;
  final StorageClient _storage;

  /// Token-less clients for public links (receiver not signed in).
  final FirestoreClient _publicFirestore;
  final StorageClient _publicStorage;

  /// Tier limits and the sending window; null disables tier checks.
  final AccountService? _account;

  /// How long files of a burned public drop stay downloadable, so the
  /// receiver can finish downloading after opening. Mirrors storage.rules.
  static const publicDownloadWindow = Duration(minutes: 15);

  String get _uid {
    final user = _auth.user;
    if (user == null) {
      throw const FirebaseRestException('NOT_SIGNED_IN', 'You are not signed in.');
    }
    return user.uid;
  }

  String _dropDoc(String code) => _firestore.documentName('drops/$code');
  String _userDoc(String uid) => _firestore.documentName('users/$uid');

  /// Uploads the files and registers the drop. Returns the created drop.
  ///
  /// [onProgress] receives overall bytes uploaded across all files.
  Future<Drop> create(
    DropRequest request, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final uid = _uid;
    final text = request.text.trim();
    if (request.isEmpty) {
      throw const DropValidationException(DropProblem.empty, 'Add some text or at least one file.');
    }
    if (text.length > DropLimits.maxTextChars) {
      throw const DropValidationException(DropProblem.textTooLong,
          'Text is too long (max ${DropLimits.maxTextChars} characters).');
    }
    if (request.files.length > DropLimits.maxFiles) {
      throw const DropValidationException(DropProblem.tooManyFiles,
          'Too many files (max ${DropLimits.maxFiles} per drop).');
    }
    if (request.ttl > DropLimits.maxTtl) {
      throw const DropValidationException(DropProblem.ttlTooLong, 'Expiry can be at most 7 days.');
    }

    final sizes = [for (final file in request.files) await file.length()];
    final total = sizes.fold(0, (a, b) => a + b);
    if (total > DropLimits.maxDropBytes) {
      throw const DropValidationException(
        DropProblem.dropTooLarge,
        'A drop can be at most ${DropLimits.maxDropBytes ~/ (1024 * 1024)} MB.',
        limitBytes: DropLimits.maxDropBytes,
      );
    }
    final trialId = await _checkTrial(request);
    final window = await _checkTier(total, mailbox: request.mailbox);
    final ttl = request.mailbox ? DropLimits.mailboxTtl : request.ttl;
    final burn = !request.mailbox && (request.isPublic || request.burnAfterRead);
    final isPublic = !request.mailbox && request.isPublic;
    var device = (request.fromDevice ?? '').trim();
    if (device.length > DropLimits.maxDeviceName) {
      device = device.substring(0, DropLimits.maxDeviceName);
    }
    final watch = Stopwatch()..start();

    // Public drops use their token as both document id and Storage folder,
    // so storage.rules can look the drop up for token-less downloads.
    final publicToken = isPublic ? DropCodes.publicToken() : null;
    final folder = 'drops/$uid/${publicToken ?? DropCodes.storageId()}';
    final uploaded = <DropFile>[];
    var done = 0;
    try {
      for (var i = 0; i < request.files.length; i++) {
        final file = request.files[i];
        final contentType = file.mimeType ?? guessContentType(file.name);
        final path = '$folder/${i}_${safeObjectName(file.name)}';
        await _storage.upload(
          path,
          file.openRead(),
          length: sizes[i],
          contentType: contentType,
          onProgress: (sent, _) => onProgress?.call(done + sent, total),
        );
        done += sizes[i];
        uploaded.add(DropFile(
          name: file.name,
          size: sizes[i],
          contentType: contentType,
          path: path,
        ));
      }

      final now = DateTime.now();
      for (var attempt = 0;; attempt++) {
        final drop = Drop(
          code: publicToken ?? DropCodes.generate(),
          ownerUid: uid,
          text: text,
          files: uploaded,
          createdAt: now,
          expiresAt: now.add(ttl),
          burnAfterRead: burn,
          isPublic: isPublic,
          mailbox: request.mailbox,
          fromDevice: request.mailbox ? device : null,
          trialId: trialId,
        );
        try {
          await _firestore.commit([
            FirestoreWrite.create(
              _dropDoc(drop.code),
              drop.toCreateMap(),
              serverTimestamps: const ['createdAt'],
            ),
            FirestoreWrite.merge(
              _userDoc(uid),
              data: {
                if (window != null) 'windowStartedAt': window.start,
                if (window != null) 'windowBytes': window.bytes,
              },
              increments: {'dropsCreated': 1, 'bytesUploaded': total},
              serverTimestamps: const ['lastActiveAt'],
            ),
            if (trialId != null)
              FirestoreWrite.merge(
                _firestore.documentName('trials/$trialId'),
                increments: {'uses': 1},
                serverTimestamps: const ['updatedAt'],
              ),
          ]);
          if (trialId != null) trialLeft.value = (trialLeft.value ?? TrialLimits.maxSends) - 1;
          if (window != null) _account?.noteSent(window.start, window.bytes);
          Telemetry.instance.event('drop_create', {
            'files': uploaded.length,
            'bytes': total,
            'has_text': text.isNotEmpty,
            'public': drop.isPublic,
            'burn': drop.burnAfterRead,
            'ttl_hours': ttl.inHours,
            'dropmail': request.mailbox,
            'duration_ms': watch.elapsedMilliseconds,
          });
          return drop;
        } on FirebaseRestException catch (e) {
          // A code collision surfaces as ALREADY_EXISTS, or as
          // PERMISSION_DENIED because the rules treat it as an update.
          final collision = e.alreadyExists || e.isPermissionDenied;
          if (!collision || attempt >= 2) rethrow;
        }
      }
    } catch (_) {
      // Don't leave orphaned objects behind if registration failed.
      for (final f in uploaded) {
        try {
          await _storage.delete(f.path);
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// During a trial: refuses what needs an account and sends past the limit.
  /// Returns this device's trial id to record the send against, or null for
  /// a real account.
  Future<String?> _checkTrial(DropRequest request) async {
    if (!(_auth.user?.isAnonymous ?? false)) return null;
    if (request.isPublic) {
      throw const DropValidationException(
        DropProblem.trialNeedsAccount,
        'Public links need an account.',
      );
    }
    final left = await trialRemaining();
    if (left <= 0) {
      throw const DropValidationException(
        DropProblem.trialUsedUp,
        'Your free tries are used up. Create an account to keep sending.',
      );
    }
    return _trial.id();
  }

  /// Sends left in this trial: the stricter of the account's count and the
  /// device's. Also updates [trialLeft].
  Future<int> trialRemaining() async {
    final id = await _trial.id();
    var used = 0;
    try {
      final device = await _firestore.get('trials/$id');
      used = (device?.data['uses'] as num?)?.toInt() ?? 0;
    } catch (_) {}
    try {
      final profile = await _firestore.get('users/$_uid');
      final own = (profile?.data['dropsCreated'] as num?)?.toInt() ?? 0;
      if (own > used) used = own;
    } catch (_) {}
    final left = (TrialLimits.maxSends - used).clamp(0, TrialLimits.maxSends);
    trialLeft.value = left;
    return left;
  }

  /// Applies the user's tier limits. Returns the sending window to store
  /// after this send, or null when tiers are not in use.
  Future<({DateTime start, int bytes})?> _checkTier(int total, {bool mailbox = false}) async {
    final account = _account;
    if (account == null) return null;
    final profile = await account.load();
    final now = account.now;
    final policy = profile.policyAt(now);
    if (mailbox && !policy.dropmail) {
      throw const DropValidationException(
        DropProblem.dropmailNeedsPremium,
        'Dropmail is part of Premium.',
      );
    }
    if (total > policy.maxDropBytes) {
      throw DropValidationException(
        DropProblem.tierDropTooLarge,
        'This drop is over your plan\'s size limit.',
        limitBytes: policy.maxDropBytes,
      );
    }
    final cap = policy.windowBytes;
    if (cap != null && profile.usedInWindow(now) + total > cap) {
      throw DropValidationException(
        DropProblem.tierQuotaExceeded,
        'You have reached your plan\'s sending limit for now.',
        limitBytes: cap,
      );
    }
    return profile.afterSending(total, now);
  }

  /// Looks a drop up by code. Returns null when it does not exist, has
  /// expired or was burned (the rules hide those from non-owners).
  Future<Drop?> find(String code) async {
    try {
      final doc = await _firestore.get('drops/$code');
      final drop = doc == null ? null : Drop.fromMap(doc.id, doc.data);
      if (drop == null || (drop.ownerUid != _uid && !drop.isActive())) {
        return _notFound();
      }
      return drop;
    } on FirebaseRestException catch (e) {
      if (e.isPermissionDenied || e.isNotFound) return _notFound();
      rethrow;
    }
  }

  /// Records that the current user opened [drop]: bumps its download counter
  /// and burns it if it is burn-after-read. No-op for the owner.
  Future<void> markReceived(Drop drop) async {
    final uid = _uid;
    if (drop.ownerUid == uid) return;
    await _firestore.commit([
      FirestoreWrite.merge(
        _dropDoc(drop.code),
        data: {if (drop.burnAfterRead) 'burned': true},
        increments: const {'downloads': 1},
        serverTimestamps: [if (drop.burnAfterRead) 'burnedAt'],
        mustExist: true,
      ),
      FirestoreWrite.merge(
        _userDoc(uid),
        increments: const {'dropsReceived': 1},
        serverTimestamps: const ['lastActiveAt'],
      ),
    ]);
    Telemetry.instance.event('drop_receive', {
      'files': drop.files.length,
      'bytes': drop.files.fold<int>(0, (a, f) => a + f.size),
      'has_text': drop.text.isNotEmpty,
      'burn': drop.burnAfterRead,
    });
  }

  /// A code that leads nowhere: mistyped, expired or already burned.
  Null _notFound() {
    Telemetry.instance.event('drop_not_found');
    return null;
  }

  /// Looks up a public drop by its link token, without signing in. Returns
  /// null if it does not exist, expired or was already opened.
  Future<Drop?> findPublic(String token) async {
    try {
      final doc = await _publicFirestore.get('drops/$token');
      if (doc == null) return null;
      final drop = Drop.fromMap(doc.id, doc.data);
      return drop.isPublic && drop.isActive() ? drop : null;
    } on FirebaseRestException catch (e) {
      if (e.isPermissionDenied || e.isNotFound) return null;
      rethrow;
    }
  }

  /// Opens (burns) a public drop. After this nobody can open the link again;
  /// its files stay downloadable for [publicDownloadWindow].
  Future<void> openPublic(Drop drop) async {
    await _publicFirestore.commit([
      FirestoreWrite.merge(
        _publicFirestore.documentName('drops/${drop.code}'),
        data: const {'burned': true},
        increments: const {'downloads': 1},
        serverTimestamps: const ['burnedAt'],
        mustExist: true,
      ),
    ]);
    Telemetry.instance.event('public_drop_open', {'files': drop.files.length});
  }

  /// Downloads a file of a public drop without signing in.
  Future<Uint8List> downloadPublic(
    DropFile file, {
    void Function(int received, int total)? onProgress,
  }) =>
      Telemetry.instance.timed(
        'file_download',
        () => _publicStorage.download(
          file.path,
          expectedLength: file.size,
          onProgress: onProgress,
        ),
        params: {'bytes': file.size, 'public': true},
      );

  /// Downloads one file of a drop into memory.
  Future<Uint8List> download(
    DropFile file, {
    void Function(int received, int total)? onProgress,
  }) async {
    final bytes = await Telemetry.instance.timed(
      'file_download',
      () => _storage.download(
        file.path,
        expectedLength: file.size,
        onProgress: onProgress,
      ),
      params: {'bytes': file.size, 'public': false},
    );
    try {
      await _firestore.commit([
        FirestoreWrite.merge(
          _userDoc(_uid),
          increments: {'bytesDownloaded': bytes.length},
          serverTimestamps: const ['lastActiveAt'],
        ),
      ]);
    } catch (_) {
      // Usage tracking is best-effort; never fail a download over it.
    }
    return bytes;
  }

  /// The current user's Dropmail: items they sent to their own devices that
  /// haven't expired, newest first.
  Future<List<Drop>> dropmail() async =>
      [for (final d in await myDrops()) if (d.mailbox && !d.isExpired()) d];

  /// The current user's drops, newest first.
  Future<List<Drop>> myDrops() async {
    final docs = await _firestore.whereEqual('drops', 'ownerUid', _uid);
    final drops = [for (final d in docs) Drop.fromMap(d.id, d.data)]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return drops;
  }

  /// Deletes a drop the current user owns, files first.
  Future<void> delete(Drop drop) async {
    for (final f in drop.files) {
      await _storage.delete(f.path);
    }
    await _firestore.delete('drops/${drop.code}');
  }

  /// Deletes the current user's expired or burned drops. Best-effort; returns
  /// how many were removed. Storage lifecycle rules and Firestore TTL (see
  /// README) are the backstop for drops whose owner never comes back.
  Future<int> cleanup() async {
    var removed = 0;
    for (final drop in await myDrops()) {
      if (drop.isActive()) continue;
      try {
        await delete(drop);
        removed++;
      } catch (_) {}
    }
    return removed;
  }

  Future<UsageStats> usage() async {
    final doc = await _firestore.get('users/$_uid');
    return doc == null ? const UsageStats() : UsageStats.fromMap(doc.data);
  }
}

/// Makes a file name safe to use as the last segment of a Storage path.
String safeObjectName(String name) {
  final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final trimmed = cleaned.length > 100 ? cleaned.substring(cleaned.length - 100) : cleaned;
  return trimmed.isEmpty ? 'file' : trimmed;
}

/// Best-effort MIME type from a file extension.
String guessContentType(String name) {
  final dot = name.lastIndexOf('.');
  final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  const types = {
    'txt': 'text/plain',
    'md': 'text/markdown',
    'csv': 'text/csv',
    'json': 'application/json',
    'html': 'text/html',
    'pdf': 'application/pdf',
    'zip': 'application/zip',
    'gz': 'application/gzip',
    'tar': 'application/x-tar',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'svg': 'image/svg+xml',
    'mp3': 'audio/mpeg',
    'wav': 'audio/wav',
    'mp4': 'video/mp4',
    'webm': 'video/webm',
    'mov': 'video/quicktime',
    'apk': 'application/vnd.android.package-archive',
    'deb': 'application/vnd.debian.binary-package',
    'doc': 'application/msword',
    'docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  };
  return types[ext] ?? 'application/octet-stream';
}
