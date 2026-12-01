import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:web/web.dart' as web;

import 'beacon.dart';
import 'nearby_radio.dart';

NearbyRadio createRadio() => WebRadio();

@JS('navigator.bluetooth')
external JSObject? get _webBluetooth;

/// Browsers can't advertise, and can't passively read advertisement data
/// without an experimental flag. What Chrome and Edge *can* do is show the
/// system Bluetooth chooser filtered to Burner devices; we then connect and
/// read the beacon id from a GATT characteristic the apps serve.
class WebRadio implements NearbyRadio {
  @override
  bool get canAdvertise => false;

  @override
  bool get canScan => false;

  @override
  bool get canPick => _webBluetooth != null && web.window.isSecureContext;

  @override
  Future<RadioStatus> prepare({required bool advertise}) async =>
      canPick && !advertise ? RadioStatus.ready : RadioStatus.unsupported;

  @override
  Future<void> turnOn() async {}

  @override
  Future<void> startAdvertising(String beaconId) async {}

  @override
  Future<void> stopAdvertising() async {}

  @override
  Stream<RadioSighting> scan() => const Stream.empty();

  @override
  Future<void> stopScan() async {}

  @override
  Future<RadioSighting?> pick() async {
    if (!canPick) return null;
    final service = Guid(BeaconPayload.gattService);
    final found = Completer<ScanResult?>();
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      if (results.isNotEmpty && !found.isCompleted) found.complete(results.last);
    });
    try {
      // On web this opens Chrome's chooser, filtered to our manufacturer id.
      await FlutterBluePlus.startScan(
        withMsd: [MsdFilter(BeaconPayload.manufacturerId)],
        webOptionalServices: [service],
      );
      final result = await found.future.timeout(const Duration(minutes: 2), onTimeout: () => null);
      if (result == null) return null;
      final device = result.device;
      // Burner is a personal / nonprofit project under the FlutterBluePlus
      // license; commercial use needs a commercial license (see README).
      await device.connect(license: License.nonprofit, mtu: null, timeout: const Duration(seconds: 15));
      try {
        final services = await device.discoverServices();
        final char = services
            .firstWhere((s) => s.uuid == service)
            .characteristics
            .firstWhere((c) => c.uuid == Guid(BeaconPayload.gattBeaconCharacteristic));
        final id = BeaconPayload.fromIdBytes(await char.read());
        return id == null ? null : RadioSighting(beaconId: id, rssi: -60);
      } finally {
        await device.disconnect();
      }
    } on FlutterBluePlusException catch (e) {
      // The user closing the chooser surfaces as an error; treat as cancel.
      if ('$e'.contains('NotFoundError') || '$e'.contains('cancel')) return null;
      rethrow;
    } finally {
      await sub.cancel();
    }
  }
}
