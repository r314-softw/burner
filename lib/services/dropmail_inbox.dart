import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/drop.dart';
import 'drop_service.dart';

/// This device's view of the user's Dropmail (Premium): items the user sent
/// to their own account, which every one of their devices picks up, even one
/// that was off when it was sent.
///
/// Which items this device has already seen is kept locally (per account),
/// so each device gets its own "new" badge and notification. Checks are
/// billed Firestore reads, so it only polls while the app is in front
/// ([setForeground]) and only for accounts that have Dropmail ([enabled]).
class DropmailInbox extends ChangeNotifier {
  DropmailInbox({
    required this._drops,
    required this.uid,
    this.pollEvery = const Duration(minutes: 2),
  });

  final DropService _drops;

  /// The signed-in account; what this device has seen is kept per account.
  final String uid;
  final Duration pollEvery;

  /// Called with the items that arrived since the last check (for a
  /// notification). Not called for items this device sent itself.
  void Function(List<Drop> arrived)? onArrived;

  List<Drop> _items = const [];
  Set<String> _seen = {};
  Set<String> _known = {};
  bool _loaded = false;
  bool _enabled = false;
  bool _foreground = true;
  Timer? _timer;
  Future<void>? _refreshing;

  List<Drop> get items => _items;

  /// Items not opened on this device yet.
  int get unseen => _items.where((d) => !_seen.contains(d.code)).length;

  bool isNew(Drop drop) => !_seen.contains(drop.code);

  bool get enabled => _enabled;

  String get _key => 'dropmail.seen.$uid';

  /// Turns polling on for accounts with Dropmail (Premium or dev).
  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    if (value) {
      await refresh();
    } else {
      _items = const [];
      notifyListeners();
    }
    _schedule();
  }

  /// In front: poll every [pollEvery]; in the background: stop.
  void setForeground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    if (value && _enabled) refresh();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (_enabled && _foreground) {
      _timer = Timer.periodic(pollEvery, (_) => refresh());
    }
  }

  Future<void> _loadSeen() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _seen = (prefs.getStringList(_key) ?? const []).toSet();
    } catch (_) {}
  }

  Future<void> _saveSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Forget codes that are gone, so the list doesn't grow forever.
      final live = {for (final d in _items) d.code};
      _seen = _seen.intersection(live.isEmpty ? _seen : live);
      await prefs.setStringList(_key, _seen.toList());
    } catch (_) {}
  }

  /// Reads the Dropmail list again. Concurrent calls share one request.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    if (!_enabled) return;
    await _loadSeen();
    final List<Drop> items;
    try {
      items = await _drops.dropmail();
    } catch (_) {
      return; // Offline: try again on the next tick.
    }
    final arrived = [
      for (final d in items)
        if (!_known.contains(d.code) && !_seen.contains(d.code)) d,
    ];
    _items = items;
    _known = {for (final d in items) d.code};
    notifyListeners();
    if (arrived.isNotEmpty) onArrived?.call(arrived);
  }

  /// This device sent [drop]: it isn't news here.
  void noteSent(Drop drop) {
    _seen.add(drop.code);
    _known.add(drop.code);
    _items = [drop, ..._items.where((d) => d.code != drop.code)];
    notifyListeners();
    _saveSeen();
  }

  Future<void> markSeen(Drop drop) async {
    if (!_seen.add(drop.code)) return;
    notifyListeners();
    await _saveSeen();
  }

  /// Deletes an item for every device.
  Future<void> remove(Drop drop) async {
    await _drops.delete(drop);
    _items = _items.where((d) => d.code != drop.code).toList();
    _seen.remove(drop.code);
    _known.remove(drop.code);
    notifyListeners();
    await _saveSeen();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
