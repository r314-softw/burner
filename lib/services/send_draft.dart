import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the user had set up on the Send page and not sent yet.
@immutable
class DraftData {
  const DraftData({
    this.text = '',
    this.ttl,
    this.burnAfterRead = false,
    this.isPublic = false,
    this.filePaths = const [],
  });

  final String text;
  final Duration? ttl;
  final bool burnAfterRead;
  final bool isPublic;

  /// Local paths of the picked files (not on web, where files have none).
  final List<String> filePaths;

  bool get isEmpty => text.isEmpty && filePaths.isEmpty;

  Map<String, Object?> toJson() => {
        'text': text,
        if (ttl != null) 'ttlMinutes': ttl!.inMinutes,
        'burn': burnAfterRead,
        'public': isPublic,
        if (filePaths.isNotEmpty) 'files': filePaths,
      };

  factory DraftData.fromJson(Map<String, Object?> json) {
    final minutes = json['ttlMinutes'];
    final files = json['files'];
    return DraftData(
      text: json['text'] is String ? json['text']! as String : '',
      ttl: minutes is int ? Duration(minutes: minutes) : null,
      burnAfterRead: json['burn'] == true,
      isPublic: json['public'] == true,
      filePaths: files is List ? files.whereType<String>().toList() : const [],
    );
  }
}

/// Keeps the Send page's unsent text, options and files on this device, so
/// leaving the app or reloading the page doesn't lose them.
///
/// Local only (shared_preferences), one draft per account so a shared
/// computer doesn't show one person's text to another. Writes are debounced.
class SendDraft {
  SendDraft(this.uid, {this.debounce = const Duration(milliseconds: 400)});

  /// The signed-in (or trial) account; `null` keeps no draft.
  final String? uid;
  final Duration debounce;

  Timer? _timer;
  DraftData? _pending;

  String get _key => 'send.draft.$uid';

  Future<DraftData?> load() async {
    if (uid == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return null;
      final draft = DraftData.fromJson(json);
      return draft.isEmpty ? null : draft;
    } catch (_) {
      return null;
    }
  }

  /// Saves [data] after [debounce]; a later call replaces an earlier one.
  void save(DraftData data) {
    if (uid == null) return;
    _pending = data;
    _timer?.cancel();
    _timer = Timer(debounce, flush);
  }

  /// Writes a pending save now (page closing, app going to the background).
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final data = _pending;
    _pending = null;
    if (data == null || uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (data.isEmpty) {
        await prefs.remove(_key);
      } else {
        await prefs.setString(_key, jsonEncode(data.toJson()));
      }
    } catch (_) {}
  }

  /// Forgets the draft (after it was sent, or the user cleared it).
  Future<void> clear() async {
    _timer?.cancel();
    _timer = null;
    _pending = null;
    if (uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }

  /// Removes every account's draft on this device (account deletion).
  static Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().where((k) => k.startsWith('send.draft.'))) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }
}
