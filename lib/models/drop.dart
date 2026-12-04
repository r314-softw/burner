/// A file attached to a drop, stored in Cloud Storage at [path].
class DropFile {
  const DropFile({
    required this.name,
    required this.size,
    required this.contentType,
    required this.path,
  });

  final String name;
  final int size;
  final String contentType;
  final String path;

  Map<String, Object?> toMap() => {
        'name': name,
        'size': size,
        'contentType': contentType,
        'path': path,
      };

  factory DropFile.fromMap(Map<String, dynamic> map) => DropFile(
        name: map['name'] as String? ?? 'file',
        size: (map['size'] as num?)?.toInt() ?? 0,
        contentType: map['contentType'] as String? ?? 'application/octet-stream',
        path: map['path'] as String,
      );
}

/// A drop: text and/or files shared under a short code.
///
/// Stored at `drops/{code}` in Firestore. See `firestore.rules` for the
/// allowed shape; keep [toMap] and the rules in sync.
class Drop {
  const Drop({
    required this.code,
    required this.ownerUid,
    required this.text,
    required this.files,
    required this.createdAt,
    required this.expiresAt,
    required this.burnAfterRead,
    this.isPublic = false,
    this.burned = false,
    this.burnedAt,
    this.downloads = 0,
    this.mailbox = false,
    this.fromDevice,
    this.trialId,
  });

  final String code;
  final String ownerUid;
  final String text;
  final List<DropFile> files;
  final DateTime createdAt;
  final DateTime expiresAt;

  /// When true, the first recipient to open the drop burns it.
  final bool burnAfterRead;

  /// Public drops are opened from a link without signing in. Their id is a
  /// long secret token instead of a short code, and they always burn.
  final bool isPublic;
  final bool burned;
  final DateTime? burnedAt;
  final int downloads;

  /// Sent to the owner's own Dropmail (Premium): only the owner can open
  /// it, on any of their devices. Older documents lack it (false).
  final bool mailbox;

  /// Name of the device a Dropmail item was sent from ("Ana's laptop").
  final String? fromDevice;

  /// Set on drops sent during a trial (no account): the device's
  /// `trials/{id}`, which the rules use to cap trial sends per device.
  final String? trialId;

  bool get hasText => text.isNotEmpty;
  bool get hasFiles => files.isNotEmpty;
  int get totalBytes => files.fold(0, (sum, f) => sum + f.size);

  bool isExpired([DateTime? now]) =>
      !(now ?? DateTime.now()).isBefore(expiresAt);

  bool isActive([DateTime? now]) => !burned && !isExpired(now);

  /// Fields written on creation. `createdAt` is set by the server.
  Map<String, Object?> toCreateMap() => {
        'ownerUid': ownerUid,
        'text': text,
        'files': files.map((f) => f.toMap()).toList(),
        'expiresAt': expiresAt,
        'burnAfterRead': burnAfterRead,
        'public': isPublic,
        'burned': false,
        'downloads': 0,
        if (mailbox) 'mailbox': true,
        if (mailbox) 'fromDevice': fromDevice ?? '',
        if (trialId != null) 'trialId': trialId,
      };

  factory Drop.fromMap(String code, Map<String, dynamic> map) => Drop(
        code: code,
        ownerUid: map['ownerUid'] as String? ?? '',
        text: map['text'] as String? ?? '',
        files: [
          for (final f in (map['files'] as List? ?? const []))
            DropFile.fromMap(f as Map<String, dynamic>),
        ],
        createdAt: map['createdAt'] as DateTime? ?? DateTime.now(),
        expiresAt: map['expiresAt'] as DateTime? ?? DateTime.now(),
        burnAfterRead: map['burnAfterRead'] as bool? ?? false,
        isPublic: map['public'] as bool? ?? false,
        burned: map['burned'] as bool? ?? false,
        burnedAt: map['burnedAt'] as DateTime?,
        downloads: (map['downloads'] as num?)?.toInt() ?? 0,
        mailbox: map['mailbox'] as bool? ?? false,
        fromDevice: map['fromDevice'] as String?,
      );
}

/// Per-user usage counters stored at `users/{uid}`.
class UsageStats {
  const UsageStats({
    this.dropsCreated = 0,
    this.bytesUploaded = 0,
    this.dropsReceived = 0,
    this.bytesDownloaded = 0,
    this.lastActiveAt,
  });

  final int dropsCreated;
  final int bytesUploaded;
  final int dropsReceived;
  final int bytesDownloaded;
  final DateTime? lastActiveAt;

  factory UsageStats.fromMap(Map<String, dynamic> map) {
    int n(String key) => (map[key] as num?)?.toInt() ?? 0;
    return UsageStats(
      dropsCreated: n('dropsCreated'),
      bytesUploaded: n('bytesUploaded'),
      dropsReceived: n('dropsReceived'),
      bytesDownloaded: n('bytesDownloaded'),
      lastActiveAt: map['lastActiveAt'] as DateTime?,
    );
  }
}
