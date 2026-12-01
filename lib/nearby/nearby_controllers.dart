import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/drop_service.dart';
import 'beacon.dart';
import 'device_identity.dart';
import 'handshake.dart';
import 'nearby_radio.dart';
import 'nearby_service.dart';

/// Turns any error into a short sentence for the Nearby UI.
typedef ErrorDescriber = String Function(Object error);

// ===========================================================================
// Receiver: "Be visible nearby"
// ===========================================================================

enum VisibilityState { off, starting, visible, unavailable }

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
    this.pollEvery = const Duration(seconds: 2),
  });

  final NearbyRadio _radio;
  final NearbyService _service;
  final DeviceIdentity _identity;
  final ErrorDescriber _describe;
  final Duration pollEvery;

  VisibilityState _state = VisibilityState.off;
  RadioStatus? _radioStatus;
  String? _error;
  String? _beaconId;
  DateTime? _visibleUntil;
  Timer? _poll;
  Timer? _autoOff;
  final _requests = <Handshake>[];
  final _seen = <String>{};
  Handshake? _accepted;

  /// Fires once per delivered transfer with the drop code to open.
  final deliveries = StreamController<String>.broadcast();

  /// Fires once per new incoming request, for a prompt.
  final newRequests = StreamController<Handshake>.broadcast();

  bool get supported => _radio.canAdvertise;

  /// This device's beacon while visible (so its own scan can skip it).
  String? get beaconId => _beaconId;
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
    final status = await _radio.prepare(advertise: true);
    _radioStatus = status;
    if (status != RadioStatus.ready) {
      _set(VisibilityState.unavailable);
      return;
    }
    final id = BeaconPayload.newId();
    try {
      _visibleUntil = await _service.publishBeacon(
        beaconId: id,
        deviceName: _identity.name,
        platform: _identity.platform,
      );
      _beaconId = id;
      await _radio.startAdvertising(id);
    } catch (e) {
      _error = _describe(e);
      await _teardown();
      _set(VisibilityState.unavailable);
      return;
    }
    _poll = Timer.periodic(pollEvery, (_) => _tick());
    _autoOff = Timer(_visibleUntil!.difference(DateTime.now()), stop);
    _set(VisibilityState.visible);
  }

  Future<void> stop() async {
    await _teardown();
    _requests.clear();
    _accepted = null;
    _set(VisibilityState.off);
  }

  Future<void> turnOnBluetooth() async {
    await _radio.turnOn();
    await start();
  }

  Future<void> accept(Handshake h) async {
    try {
      await _service.respond(h, accept: true);
      _accepted = h;
      _requests.removeWhere((r) => r.id == h.id);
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

  Future<void> _tick() async {
    final id = _beaconId;
    if (id == null) return;
    try {
      final accepted = _accepted;
      if (accepted != null) {
        final h = await _service.fetch(accepted.id);
        if (h == null || h.status == HandshakeStatus.cancelled || h.isExpired) {
          _accepted = null;
          _error = 'The sender cancelled.';
          notifyListeners();
        } else if (h.status == HandshakeStatus.delivered && h.dropCode.isNotEmpty) {
          _accepted = null;
          deliveries.add(h.dropCode);
          notifyListeners();
        }
        return;
      }
      final pending = (await _service.incoming(id))
          .where((h) => h.status == HandshakeStatus.pending)
          .toList();
      _requests
        ..clear()
        ..addAll(pending);
      for (final h in pending) {
        if (_seen.add(h.id)) newRequests.add(h);
      }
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
    _beaconId = null;
    _visibleUntil = null;
    await _radio.stopAdvertising();
    if (id != null) {
      try {
        await _service.withdrawBeacon(id);
      } catch (_) {}
    }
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
    this.ownBeaconId,
  });

  final NearbyRadio _radio;
  final NearbyService _service;
  final DropService _drops;
  final DeviceIdentity _identity;
  final ErrorDescriber _describe;
  final Duration pollEvery;

  /// This device's own beacon (if it's visible too), hidden from results.
  final String? Function()? ownBeaconId;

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

  bool get supported => _radio.canScan;
  SendStage get stage => _stage;
  RadioStatus? get radioStatus => _radioStatus;
  String? get error => _error;
  Handshake? get handshake => _handshake;
  NearbyDevice? get target => _target;
  double? get progress => _progress;

  /// Devices heard so far, closest first.
  List<NearbyDevice> get devices => _devices.values.toList()
    ..sort((a, b) => (b.rssi ?? -127).compareTo(a.rssi ?? -127));

  Future<void> startScan() async {
    _error = null;
    _devices.clear();
    final status = await _radio.prepare(advertise: false);
    _radioStatus = status;
    if (status != RadioStatus.ready) {
      _set(SendStage.idle);
      return;
    }
    _set(SendStage.scanning);
    await _scan?.cancel();
    _scan = _radio.scan().listen(_onSighting, onError: (Object e) {
      _error = _describe(e);
      notifyListeners();
    });
  }

  Future<void> turnOnBluetooth() async {
    await _radio.turnOn();
    await startScan();
  }

  Future<void> _onSighting(RadioSighting s) async {
    if (s.beaconId == ownBeaconId?.call()) return;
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
        _devices[s.beaconId] = device.withRssi(s.rssi);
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
      for (final f in request.files) {
        bytes += await f.length();
      }
      h = await _service.request(
        device: device,
        fromName: _identity.name,
        fileCount: request.files.length,
        totalBytes: bytes,
        hasText: request.text.trim().isNotEmpty,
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
      _error = 'No answer from ${device.deviceName}. The request expired.';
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
    _stage = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _scan?.cancel();
    _radio.stopScan();
    final h = _handshake;
    if (h != null && _stage == SendStage.waiting) _service.cancel(h);
    super.dispose();
  }
}
