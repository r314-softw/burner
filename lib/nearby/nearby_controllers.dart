import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/drop_service.dart';
import 'beacon.dart';
import 'device_identity.dart';
import 'handshake.dart';
import 'nearby_radio.dart';
import 'nearby_service.dart';
import 'nearby_settings.dart';
import '../telemetry/telemetry.dart';

/// Turns any error (or [NearbyNotice]) into a short sentence for the UI.
typedef ErrorDescriber = String Function(Object error);

/// Non-error outcomes the UI explains in the user's language.
class NearbyNotice {
  const NearbyNotice.senderCancelled() : kind = NearbyNoticeKind.senderCancelled, deviceName = null;
  const NearbyNotice.noAnswer(this.deviceName) : kind = NearbyNoticeKind.noAnswer;

  final NearbyNoticeKind kind;
  final String? deviceName;
}

enum NearbyNoticeKind { senderCancelled, noAnswer }

// ===========================================================================
// Receiver: "Be visible nearby"
// ===========================================================================

enum VisibilityState { off, starting, visible, unavailable }

/// A transfer the sender handed over: the drop to open and who sent it.
class Delivery {
  const Delivery({required this.code, required this.handshake});

  final String code;
  final Handshake handshake;
}

/// Makes this device discoverable and handles incoming send requests.
///
/// While visible: advertises a random beacon id over Bluetooth, keeps
/// `nearby/{id}` in Firestore, and polls for handshakes. After the user
/// accepts one it waits for the sender to deliver, then exposes the drop
/// code through [onDelivered]. Visibility turns itself off after
/// [NearbyLimits.visibleFor].
class NearbyReceiver extends ChangeNotifier {
  NearbyReceiver({
    required this._radio,
    required this._service,
    required this._identity,
    required this._describe,
    this.settings,
    this.pushDeviceId,
    this.pollEvery = const Duration(seconds: 3),
    this.backgroundPollEvery = const Duration(seconds: 30),
    this.renewMargin = const Duration(minutes: 1),
    this.oldBeaconGrace = const Duration(seconds: 20),
  });

  final NearbyRadio _radio;
  final NearbyService _service;
  final DeviceIdentity _identity;
  final ErrorDescriber _describe;

  /// This device's push id (Android with FCM), written to the beacon so the
  /// push function can reach it. Null where there's no push.
  final String? Function()? pushDeviceId;

  /// How often to check for requests while the app is on screen.
  final Duration pollEvery;

  /// How often to check while the app is in the background (tray, closed
  /// Android app). Each check is a billed Firestore read even when nothing
  /// arrived, so this sets most of the running cost; see docs/COSTS.md.
  final Duration backgroundPollEvery;

  /// Preferences: stay visible, broadcast to everyone, trusted people. Null
  /// keeps the old behaviour (visible for 10 minutes, asks every time).
  final NearbySettings? settings;

  /// How long before the beacon expires it is renewed (when staying visible).
  final Duration renewMargin;

  /// How long a replaced beacon stays registered so in-flight requests work.
  final Duration oldBeaconGrace;

  VisibilityState _state = VisibilityState.off;
  RadioStatus? _radioStatus;
  String? _error;
  String? _beaconId;
  DateTime? _visibleUntil;
  Timer? _poll;
  Timer? _autoOff;
  final _oldBeacons = <String, Timer>{};
  final _requests = <Handshake>[];
  final _seen = <String>{};
  Handshake? _accepted;

  /// Fires once per delivered transfer with the drop to open and its sender.
  final deliveries = StreamController<Delivery>.broadcast();

  /// Fires once per new incoming request, for a prompt.
  final newRequests = StreamController<Handshake>.broadcast();

  /// Nearby always works between your own devices; Bluetooth adds others.
  bool get supported => true;

  /// Visible to this account's devices only (no Bluetooth broadcast), e.g.
  /// on the web or with Bluetooth off.
  bool get accountOnly => _accountOnly;
  bool _accountOnly = false;

  /// This device's beacon while visible (so its own scan can skip it).
  String? get beaconId => _beaconId;

  /// Every beacon this device still has up: the current one and those
  /// being retired after a renewal. Senders on this device hide them.
  Set<String> get ownBeaconIds => {?_beaconId, ..._oldBeacons.keys};
  VisibilityState get state => _state;
  RadioStatus? get radioStatus => _radioStatus;
  String? get error => _error;
  DateTime? get visibleUntil => _visibleUntil;
  String get deviceName => _identity.name;
  DeviceIdentity get identity => _identity;
  List<Handshake> get requests => List.unmodifiable(_requests);

  /// The request the user accepted, while waiting for delivery.
  Handshake? get accepted => _accepted;

  Future<void> start() async {
    if (_state == VisibilityState.starting || _state == VisibilityState.visible) return;
    _set(VisibilityState.starting);
    _error = null;
    final status = _radio.canAdvertise
        ? await _radio.prepare(advertise: true)
        : RadioStatus.unsupported;
    _radioStatus = status;
    await _withdrawLeftovers();
    final id = BeaconPayload.newId();
    try {
      _visibleUntil = await _service.publishBeacon(
        beaconId: id,
        deviceName: _identity.name,
        platform: _identity.platform,
        deviceId: pushDeviceId?.call() ?? _identity.installId,
      );
      _beaconId = id;
      _remember();
      _accountOnly = true;
      if (status == RadioStatus.ready && (settings?.everyone ?? true)) {
        try {
          await _radio.startAdvertising(id);
          _accountOnly = false;
        } catch (e) {
          // Still visible to your own devices; say why others can't see us.
          _error = _describe(e);
        }
      }
    } catch (e) {
      _error = _describe(e);
      await _teardown();
      _set(VisibilityState.unavailable);
      return;
    }
    _schedulePoll();
    _scheduleExpiry();
    _set(VisibilityState.visible);
  }

  /// Stays visible forever (renewing the beacon) or turns off when it expires.
  void _scheduleExpiry() {
    _autoOff?.cancel();
    final left = _visibleUntil!.difference(DateTime.now());
    if (settings?.stayVisible ?? false) {
      final wait = left - renewMargin;
      _autoOff = Timer(wait.isNegative ? Duration.zero : wait, _renew);
    } else {
      _autoOff = Timer(left, stop);
    }
  }

  /// Swaps the beacon for a fresh random id before the old one expires, so
  /// the device stays visible without being trackable by one id for long.
  Future<void> _renew() async {
    if (_state != VisibilityState.visible) return;
    if (_accepted != null) {
      // Mid-transfer: renew once it's done.
      _autoOff = Timer(const Duration(seconds: 20), _renew);
      return;
    }
    final old = _beaconId;
    final id = BeaconPayload.newId();
    try {
      _visibleUntil = await _service.publishBeacon(
        beaconId: id,
        deviceName: _identity.name,
        platform: _identity.platform,
        deviceId: pushDeviceId?.call() ?? _identity.installId,
      );
      _beaconId = id;
      _remember();
      if (!_accountOnly) {
        await _radio.stopAdvertising();
        await _radio.startAdvertising(id);
      }
      if (old != null) {
        _oldBeacons[old] = Timer(oldBeaconGrace, () => _retire(old));
      }
      _scheduleExpiry();
      notifyListeners();
    } catch (_) {
      // Offline or the radio hiccuped: try again shortly, before it expires.
      _autoOff = Timer(const Duration(seconds: 30), _renew);
    }
  }

  Future<void> _retire(String beaconId) async {
    _oldBeacons.remove(beaconId)?.cancel();
    try {
      await _service.withdrawBeacon(beaconId);
    } catch (_) {}
    _remember();
  }

  static const _beaconsKey = 'burner.nearby.beacons';

  /// Keeps the ids of this device's live beacons, so a run that ended
  /// without [stop] (killed, crashed) can withdraw them next time.
  Future<void> _remember() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_beaconsKey, ownBeaconIds.toList());
    } catch (_) {}
  }

  Future<void> _withdrawLeftovers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final left = prefs.getStringList(_beaconsKey) ?? const [];
      for (final id in left) {
        if (ownBeaconIds.contains(id)) continue;
        try {
          await _service.withdrawBeacon(id);
        } catch (_) {}
      }
      await prefs.remove(_beaconsKey);
    } catch (_) {}
  }

  Future<void> stop() async {
    await _teardown();
    _requests.clear();
    _accepted = null;
    _set(VisibilityState.off);
  }

  /// Applies changed [settings] (e.g. broadcast to everyone) right away.
  Future<void> restart() async {
    if (_state != VisibilityState.visible) return;
    // Never drop a transfer that is on its way; the new settings apply the
    // next time visibility starts.
    if (_accepted != null) return;
    await stop();
    await start();
  }

  /// Turns Bluetooth on (Android) and restarts visibility with broadcasting.
  Future<void> turnOnBluetooth() async {
    await _radio.turnOn();
    if (_state == VisibilityState.visible) await stop();
    await start();
  }

  bool _isTrusted(Handshake h) =>
      h.fromUid == _service.currentUid ||
      (settings?.isTrusted(h.fromEmail) ?? false);

  /// A request that arrived by push (FCM) instead of polling. Re-reads it so
  /// only a real, pending request addressed to this account goes on. Returns
  /// null when it's invalid, already handled, or was accepted right away
  /// because the sender is trusted. [force] skips the "already seen" check
  /// (the user pressed a button on the push notification).
  Future<Handshake?> claimPushed(String id, {bool force = false}) async {
    Handshake? found;
    try {
      found = await _service.fetch(id);
    } catch (_) {
      return null;
    }
    final h = found;
    if (h == null ||
        h.isExpired ||
        h.status != HandshakeStatus.pending ||
        h.toUid != _service.currentUid) {
      return null;
    }
    if (!_seen.add(h.id) && !force) return null;
    if (_isTrusted(h)) {
      await accept(h);
      return null;
    }
    if (!_requests.any((r) => r.id == h.id)) {
      _requests.add(h);
      notifyListeners();
    }
    return h;
  }

  Future<void> accept(Handshake h) async {
    try {
      await _service.respond(h, accept: true);
      Telemetry.instance.event('nearby_accept', {
        'auto': _isTrusted(h),
        'files': h.fileCount,
        'bytes': h.totalBytes,
      });
      _accepted = h;
      _requests.removeWhere((r) => r.id == h.id);
      // Accepted from a push while not visible: still wait for the delivery.
      if (_poll?.isActive != true) _schedulePoll();
      notifyListeners();
    } catch (e) {
      _error = _describe(e);
      notifyListeners();
    }
  }

  Future<void> decline(Handshake h) async {
    _requests.removeWhere((r) => r.id == h.id);
    notifyListeners();
    try {
      await _service.respond(h, accept: false);
    } catch (_) {}
  }

  bool _foreground = true;

  /// Whether the app is on screen; the receiver checks for requests every
  /// [pollEvery] in front and every [backgroundPollEvery] behind.
  bool get foreground => _foreground;

  void setForeground(bool value) {
    if (value == _foreground) return;
    _foreground = value;
    // Coming back to the front: check right away instead of waiting.
    if (value && _poll != null) _schedulePoll(Duration.zero);
  }

  /// Fast while the app is in front or a transfer is on its way.
  Duration get currentPollInterval =>
      _foreground || _accepted != null ? pollEvery : backgroundPollEvery;

  void _schedulePoll([Duration? delay]) {
    _poll?.cancel();
    _poll = Timer(delay ?? currentPollInterval, () async {
      await _tick();
      if (_poll != null && (_beaconId != null || _accepted != null)) {
        _schedulePoll();
      }
    });
  }

  Future<void> _tick() async {
    final id = _beaconId;
    if (id == null && _accepted == null) return;
    try {
      final accepted = _accepted;
      if (accepted != null) {
        final h = await _service.fetch(accepted.id);
        if (h == null || h.status == HandshakeStatus.cancelled || h.isExpired) {
          _accepted = null;
          _error = _describe(const NearbyNotice.senderCancelled());
          notifyListeners();
        } else if (h.status == HandshakeStatus.delivered && h.dropCode.isNotEmpty) {
          _accepted = null;
          deliveries.add(Delivery(code: h.dropCode, handshake: h));
          notifyListeners();
        }
        return;
      }
      if (id == null) return;
      final pending = (await _service.incomingFor({id, ..._oldBeacons.keys}))
          .where((h) => h.status == HandshakeStatus.pending)
          .toList();
      for (final h in pending) {
        if (!_seen.add(h.id)) continue;
        if (_isTrusted(h)) {
          // Your own devices and people you trusted: no question asked.
          await accept(h);
          return;
        }
        newRequests.add(h);
      }
      _requests
        ..clear()
        ..addAll(pending.where((h) => h.id != _accepted?.id));
      notifyListeners();
    } catch (_) {
      // Transient network error: try again on the next tick.
    }
  }

  Future<void> _teardown() async {
    _poll?.cancel();
    _autoOff?.cancel();
    _poll = null;
    _autoOff = null;
    final id = _beaconId;
    final old = _oldBeacons.keys.toList();
    for (final timer in _oldBeacons.values) {
      timer.cancel();
    }
    _oldBeacons.clear();
    _beaconId = null;
    _visibleUntil = null;
    await _radio.stopAdvertising();
    for (final beacon in [?id, ...old]) {
      try {
        await _service.withdrawBeacon(beacon);
      } catch (_) {}
    }
    await _remember();
  }

  void _set(VisibilityState s) {
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _teardown();
    deliveries.close();
    newRequests.close();
    super.dispose();
  }
}

// ===========================================================================
// Sender: "Send to a nearby device"
// ===========================================================================

enum SendStage { idle, scanning, waiting, uploading, delivered, declined, failed }

/// Finds visible devices and sends the current files/text to one of them.
class NearbySender extends ChangeNotifier {
  NearbySender({
    required this._radio,
    required this._service,
    required this._drops,
    required this._identity,
    required this._describe,
    this.pollEvery = const Duration(milliseconds: 1500),
    this.accountPollEvery = const Duration(seconds: 3),
    this.ownBeaconIds,
  });

  final NearbyRadio _radio;
  final NearbyService _service;
  final DropService _drops;
  final DeviceIdentity _identity;
  final ErrorDescriber _describe;
  final Duration pollEvery;
  final Duration accountPollEvery;

  /// This device's own beacons (if it's visible too), hidden from results.
  final Set<String> Function()? ownBeaconIds;

  bool _isOwn(String beaconId) => ownBeaconIds?.call().contains(beaconId) ?? false;

  SendStage _stage = SendStage.idle;
  RadioStatus? _radioStatus;
  String? _error;
  final _devices = <String, NearbyDevice>{};
  final _lookingUp = <String>{};
  StreamSubscription<RadioSighting>? _scan;
  Handshake? _handshake;
  NearbyDevice? _target;
  double? _progress;
  bool _disposed = false;

  /// Nearby always lists your own devices; Bluetooth adds others.
  bool get supported => true;

  /// Whether the user can open the browser's Bluetooth chooser.
  bool get canPick => _radio.canPick;
  bool _picking = false;
  bool get picking => _picking;
  Timer? _accountPoll;
  SendStage get stage => _stage;
  RadioStatus? get radioStatus => _radioStatus;
  String? get error => _error;
  Handshake? get handshake => _handshake;
  NearbyDevice? get target => _target;
  double? get progress => _progress;

  /// Devices heard so far, closest first. A device can have several live
  /// beacons for a while (renewals, a run that never stopped), so each
  /// device (account, platform, install, or name on older beacons) is
  /// listed once: its newest beacon,
  /// with the best signal any of them had.
  List<NearbyDevice> get devices {
    final byDevice = <(String, String, String), NearbyDevice>{};
    for (final d in _devices.values) {
      final key = (d.ownerUid, d.platform, d.deviceId ?? d.deviceName);
      final seen = byDevice[key];
      if (seen == null) {
        byDevice[key] = d;
        continue;
      }
      final newest = d.expiresAt.isAfter(seen.expiresAt) ? d : seen;
      final rssi = [?d.rssi, ?seen.rssi].fold<int?>(null, (a, b) => a == null || b > a ? b : a);
      byDevice[key] = newest.copyWith(rssi: rssi);
    }
    return byDevice.values.toList()
      ..sort((a, b) => (b.rssi ?? -127).compareTo(a.rssi ?? -127));
  }

  Future<void> startScan() async {
    _error = null;
    _devices.clear();
    _lookingUp.clear();
    final status = _radio.canScan || _radio.canPick
        ? await _radio.prepare(advertise: false)
        : RadioStatus.unsupported;
    _radioStatus = status;
    _set(SendStage.scanning);

    // Your own visible devices, on every platform.
    _accountPoll?.cancel();
    _pollAccount();
    _accountPoll = Timer.periodic(accountPollEvery, (_) => _pollAccount());

    // Everyone else nearby, where the platform can scan in the background.
    await _scan?.cancel();
    _scan = null;
    if (_radio.canScan && status == RadioStatus.ready) {
      _scan = _radio.scan().listen(_onSighting, onError: (Object e) {
        _error = _describe(e);
        notifyListeners();
      });
    }
  }

  /// Web: lets the user pick a device in the browser's Bluetooth chooser.
  Future<void> pickWithBluetooth() async {
    if (!_radio.canPick || _picking) return;
    _picking = true;
    _error = null;
    notifyListeners();
    try {
      final s = await _radio.pick();
      if (s != null) await _onSighting(s);
    } catch (e) {
      _error = _describe(e);
    } finally {
      _picking = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _pollAccount() async {
    if (_disposed || _stage != SendStage.scanning) return;
    try {
      final mine = await _service.myDevices();
      if (_disposed) return;
      for (final d in mine) {
        if (_isOwn(d.beaconId)) continue;
        final known = _devices[d.beaconId];
        _devices[d.beaconId] = d.copyWith(rssi: known?.rssi);
      }
      // Drop own devices that stopped being visible.
      final live = {for (final d in mine) d.beaconId};
      _devices.removeWhere((id, d) => d.sameAccount && d.rssi == null && !live.contains(id));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> turnOnBluetooth() async {
    await _radio.turnOn();
    await startScan();
  }

  Future<void> _onSighting(RadioSighting s) async {
    if (_isOwn(s.beaconId)) return;
    final known = _devices[s.beaconId];
    if (known != null) {
      _devices[s.beaconId] = known.withRssi(s.rssi);
      notifyListeners();
      return;
    }
    if (!_lookingUp.add(s.beaconId)) return;
    try {
      final device = await _service.lookup(s.beaconId);
      if (device != null && !_disposed) {
        _devices[s.beaconId] = device.copyWith(
          rssi: s.rssi,
          sameAccount: device.ownerUid == _service.currentUid,
        );
        notifyListeners();
      }
    } catch (_) {
      _lookingUp.remove(s.beaconId); // retry on the next sighting
    }
  }

  /// Sends [request] to [device]: ask, wait for accept, upload, deliver.
  Future<void> sendTo(NearbyDevice device, DropRequest request) async {
    await _stopScan();
    _target = device;
    _error = null;
    _progress = null;
    _set(SendStage.waiting);

    Handshake h;
    try {
      var bytes = 0;
      final previews = <RequestFile>[];
      for (final f in request.files) {
        final size = await f.length();
        bytes += size;
        previews.add(RequestFile(
          name: f.name,
          type: f.mimeType ?? guessContentType(f.name),
          size: size,
        ));
      }
      h = await _service.request(
        device: device,
        fromName: _identity.name,
        fileCount: request.files.length,
        totalBytes: bytes,
        hasText: request.text.trim().isNotEmpty,
        files: previews,
      );
      _handshake = h;
      notifyListeners();
    } catch (e) {
      return _fail(e);
    }

    final answer = await _waitForAnswer(h);
    if (_disposed || _stage != SendStage.waiting) return;
    if (answer == null) {
      await _service.cancel(h);
      _error = _describe(NearbyNotice.noAnswer(device.deviceName));
      return _set(SendStage.failed);
    }
    if (answer.status != HandshakeStatus.accepted) {
      return _set(SendStage.declined);
    }

    _set(SendStage.uploading);
    try {
      final drop = await _drops.create(
        DropRequest(
          text: request.text,
          files: request.files,
          ttl: NearbyLimits.dropTtl,
          burnAfterRead: true,
        ),
        onProgress: (sent, total) {
          if (total > 0 && !_disposed) {
            _progress = sent / total;
            notifyListeners();
          }
        },
      );
      await _service.deliver(h, drop.code);
      _set(SendStage.delivered);
    } catch (e) {
      await _service.cancel(h);
      _fail(e);
    }
  }

  /// Polls until the receiver answers, the request expires, or [cancel].
  Future<Handshake?> _waitForAnswer(Handshake h) async {
    while (!_disposed && _stage == SendStage.waiting && !h.isExpired) {
      await Future<void>.delayed(pollEvery);
      try {
        final now = await _service.fetch(h.id);
        if (now == null) return null;
        if (now.status != HandshakeStatus.pending) return now;
      } catch (_) {
        // Keep waiting through transient errors.
      }
    }
    return null;
  }

  /// Stops scanning, or withdraws the pending request.
  Future<void> cancel() async {
    await _stopScan();
    final h = _handshake;
    if (h != null && _stage == SendStage.waiting) await _service.cancel(h);
    reset();
  }

  void reset() {
    _handshake = null;
    _target = null;
    _progress = null;
    _error = null;
    _set(SendStage.idle);
  }

  Future<void> _stopScan() async {
    _accountPoll?.cancel();
    _accountPoll = null;
    await _scan?.cancel();
    _scan = null;
    await _radio.stopScan();
  }

  void _fail(Object e) {
    _error = _describe(e);
    _set(SendStage.failed);
  }

  void _set(SendStage s) {
    if (_disposed) return;
    if (s == SendStage.delivered || s == SendStage.declined || s == SendStage.failed) {
      Telemetry.instance.event('nearby_send', {
        'result': s.name,
        'same_account': _target?.sameAccount,
      });
    }
    _stage = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _accountPoll?.cancel();
    _scan?.cancel();
    _radio.stopScan();
    final h = _handshake;
    if (h != null && _stage == SendStage.waiting) _service.cancel(h);
    super.dispose();
  }
}
