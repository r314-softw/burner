import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bluez/bluez.dart';
import 'package:dbus/dbus.dart';
import 'package:flutter_ble_peripheral/flutter_ble_peripheral.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'beacon.dart';
import 'nearby_radio.dart';
import 'nearby_radio_unsupported.dart';

NearbyRadio createRadio() {
  if (Platform.isAndroid) return NativeRadio(_AndroidAdvertiser());
  if (Platform.isLinux) return NativeRadio(_LinuxAdvertiser());
  return UnsupportedRadio();
}

/// Broadcasting is platform-specific; scanning goes through flutter_blue_plus
/// everywhere.
abstract class Advertiser {
  Future<bool> ensurePermission();
  Future<void> start(List<int> manufacturerData);
  Future<void> stop();
}

class NativeRadio implements NearbyRadio {
  NativeRadio(this._advertiser);

  final Advertiser _advertiser;

  @override
  bool get canAdvertise => true;

  @override
  bool get canScan => true;

  @override
  Future<RadioStatus> prepare({required bool advertise}) async {
    try {
      if (!await FlutterBluePlus.isSupported) return RadioStatus.unsupported;
      if (advertise && !await _advertiser.ensurePermission()) return RadioStatus.denied;
      final state = await FlutterBluePlus.adapterState
          .where((s) => s != BluetoothAdapterState.unknown)
          .first
          .timeout(const Duration(seconds: 3), onTimeout: () => BluetoothAdapterState.unknown);
      return switch (state) {
        BluetoothAdapterState.on => RadioStatus.ready,
        BluetoothAdapterState.unauthorized => RadioStatus.denied,
        BluetoothAdapterState.unavailable => RadioStatus.unsupported,
        _ => RadioStatus.off,
      };
    } catch (_) {
      return RadioStatus.unsupported;
    }
  }

  @override
  Future<void> turnOn() async {
    if (Platform.isAndroid) await FlutterBluePlus.turnOn();
  }

  @override
  Future<void> startAdvertising(String beaconId) =>
      _advertiser.start(BeaconPayload.encode(beaconId));

  @override
  Future<void> stopAdvertising() => _advertiser.stop();

  @override
  Stream<RadioSighting> scan() {
    late StreamController<RadioSighting> out;
    StreamSubscription<List<ScanResult>>? sub;
    out = StreamController<RadioSighting>(
      onListen: () async {
        sub = FlutterBluePlus.onScanResults.listen((results) {
          for (final r in results) {
            final data = r.advertisementData.manufacturerData[BeaconPayload.manufacturerId];
            final id = data == null ? null : BeaconPayload.decode(data);
            if (id != null) out.add(RadioSighting(beaconId: id, rssi: r.rssi));
          }
        }, onError: out.addError);
        try {
          await FlutterBluePlus.startScan(
            withMsd: [
              MsdFilter(BeaconPayload.manufacturerId, data: BeaconPayload.filterPrefix),
            ],
            continuousUpdates: true,
            androidScanMode: AndroidScanMode.lowLatency,
          );
        } catch (e) {
          out.addError(e);
        }
      },
      onCancel: () async {
        await sub?.cancel();
        await stopScan();
      },
    );
    return out.stream;
  }

  @override
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }
}

class _AndroidAdvertiser implements Advertiser {
  final _peripheral = FlutterBlePeripheral();

  @override
  Future<bool> ensurePermission() async {
    final state = await _peripheral.hasPermission();
    if (state == PeripheralBluetoothState.granted) return true;
    return await _peripheral.requestPermission() == PeripheralBluetoothState.granted;
  }

  @override
  Future<void> start(List<int> manufacturerData) async {
    await _peripheral.start(
      advertiseData: AdvertiseDataCore(
        manufacturerId: BeaconPayload.manufacturerId,
        manufacturerData: Uint8List.fromList(manufacturerData),
      ),
      // Medium power keeps the beacon roughly "same room" range.
      androidSettings: const AndroidAdvertiseSettings(
        advertiseSettings: AdvertiseSettings(
          advertiseMode: AdvertiseMode.advertiseModeLowLatency,
          txPowerLevel: AdvertiseTxPower.advertiseTxPowerMedium,
          connectable: false,
          timeout: 0,
        ),
      ),
    );
  }

  @override
  Future<void> stop() async {
    try {
      await _peripheral.stop();
    } catch (_) {}
  }
}

/// Advertises through BlueZ's LEAdvertisingManager1 over D-Bus.
class _LinuxAdvertiser implements Advertiser {
  BlueZClient? _client;
  BlueZAdapter? _adapter;
  BlueZAdvertisement? _advert;

  @override
  Future<bool> ensurePermission() async => true;

  @override
  Future<void> start(List<int> manufacturerData) async {
    await stop();
    final client = _client ??= BlueZClient();
    if (_adapter == null) {
      await client.connect();
      if (client.adapters.isEmpty) throw StateError('No Bluetooth adapter found.');
      _adapter = client.adapters.first;
    }
    _advert = await _adapter!.advertisingManager.registerAdvertisement(
      type: BlueZAdvertisementType.broadcast,
      manufacturerData: {
        const BlueZManufacturerId(BeaconPayload.manufacturerId):
            DBusArray.byte(manufacturerData),
      },
    );
  }

  @override
  Future<void> stop() async {
    final advert = _advert;
    _advert = null;
    if (advert == null) return;
    try {
      await _adapter?.advertisingManager.unregisterAdvertisement(advert);
    } catch (_) {}
  }
}
