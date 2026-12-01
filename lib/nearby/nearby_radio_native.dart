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

  /// Native apps scan in the background instead of using a chooser.
  @override
  bool get canPick => false;

  @override
  Future<RadioSighting?> pick() async => null;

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
      // Connectable + one read-only characteristic, so a browser that picked
      // this device in its Bluetooth chooser can read the beacon id.
      gattServer: const GattServerSettings(
        serviceUuid: BeaconPayload.gattService,
        characteristics: [
          GattCharacteristic(
            uuid: BeaconPayload.gattBeaconCharacteristic,
            properties: {GattCharacteristicProperty.read},
          ),
        ],
      ),
      // Medium power keeps the beacon roughly "same room" range.
      androidSettings: const AndroidAdvertiseSettings(
        advertiseSettings: AdvertiseSettings(
          advertiseMode: AdvertiseMode.advertiseModeLowLatency,
          txPowerLevel: AdvertiseTxPower.advertiseTxPowerMedium,
          connectable: true,
          timeout: 0,
        ),
      ),
    );
    // Value returned to centrals that read the characteristic.
    await _peripheral.sendData(
      Uint8List.fromList(manufacturerData.sublist(BeaconPayload.filterPrefix.length)),
      characteristicUuid: BeaconPayload.gattBeaconCharacteristic,
    );
  }

  @override
  Future<void> stop() async {
    try {
      await _peripheral.stop();
    } catch (_) {}
  }
}

/// Advertises through BlueZ's LEAdvertisingManager1 and serves the beacon id
/// through a one-characteristic GATT application (GattManager1), both over
/// the system D-Bus.
class _LinuxAdvertiser implements Advertiser {
  DBusClient? _bus;
  BlueZClient? _client;
  BlueZAdapter? _adapter;
  DBusObjectPath? _adapterPath;
  BlueZAdvertisement? _advert;
  _GattApplication? _gatt;

  @override
  Future<bool> ensurePermission() async => true;

  @override
  Future<void> start(List<int> manufacturerData) async {
    await stop();
    final bus = _bus ??= DBusClient.system();
    final client = _client ??= BlueZClient(bus: bus);
    if (_adapter == null) {
      await client.connect();
      if (client.adapters.isEmpty) throw StateError('No Bluetooth adapter found.');
      _adapter = client.adapters.first;
      _adapterPath = await _findAdapterPath(bus);
    }

    final rawId = manufacturerData.sublist(BeaconPayload.filterPrefix.length);
    final gatt = _GattApplication(rawId);
    await gatt.register(bus);
    _gatt = gatt;
    final adapterPath = _adapterPath;
    if (adapterPath != null) {
      try {
        await DBusRemoteObject(bus, name: 'org.bluez', path: adapterPath).callMethod(
          'org.bluez.GattManager1',
          'RegisterApplication',
          [gatt.path, DBusDict.stringVariant({})],
          replySignature: DBusSignature(''),
        );
        gatt.registered = true;
      } catch (_) {
        // GATT is only needed for browsers; apps still find us by advertisement.
      }
    }

    _advert = await _adapter!.advertisingManager.registerAdvertisement(
      type: BlueZAdvertisementType.peripheral,
      manufacturerData: {
        const BlueZManufacturerId(BeaconPayload.manufacturerId): DBusArray.byte(manufacturerData),
      },
    );
  }

  /// D-Bus path of the first adapter that can serve GATT (e.g. /org/bluez/hci0).
  static Future<DBusObjectPath?> _findAdapterPath(DBusClient bus) async {
    final objects = await DBusRemoteObjectManager(bus, name: 'org.bluez', path: DBusObjectPath('/'))
        .getManagedObjects();
    for (final entry in objects.entries) {
      if (entry.value.containsKey('org.bluez.GattManager1')) return entry.key;
    }
    return null;
  }

  @override
  Future<void> stop() async {
    final advert = _advert;
    _advert = null;
    if (advert != null) {
      try {
        await _adapter?.advertisingManager.unregisterAdvertisement(advert);
      } catch (_) {}
    }
    final gatt = _gatt;
    _gatt = null;
    final bus = _bus;
    if (gatt != null && bus != null) {
      if (gatt.registered && _adapterPath != null) {
        try {
          await DBusRemoteObject(bus, name: 'org.bluez', path: _adapterPath!).callMethod(
            'org.bluez.GattManager1',
            'UnregisterApplication',
            [gatt.path],
            replySignature: DBusSignature(''),
          );
        } catch (_) {}
      }
      await gatt.unregister(bus);
    }
  }
}

/// Minimal BlueZ GATT application: one primary service with one read-only
/// characteristic holding the beacon id. BlueZ discovers it through
/// org.freedesktop.DBus.ObjectManager on [path].
class _GattApplication {
  _GattApplication(List<int> value)
      : _root = DBusObject(DBusObjectPath('/com/burner/nearby'), isObjectManager: true) {
    _service = _GattObject(
      DBusObjectPath('/com/burner/nearby/service0'),
      'org.bluez.GattService1',
      {'UUID': const DBusString(BeaconPayload.gattService), 'Primary': const DBusBoolean(true)},
    );
    _characteristic = _GattObject(
      DBusObjectPath('/com/burner/nearby/service0/char0'),
      'org.bluez.GattCharacteristic1',
      {
        'UUID': const DBusString(BeaconPayload.gattBeaconCharacteristic),
        'Service': _service.path,
        'Flags': DBusArray.string(['read']),
      },
      readValue: value,
    );
  }

  final DBusObject _root;
  late final _GattObject _service;
  late final _GattObject _characteristic;
  bool registered = false;

  DBusObjectPath get path => _root.path;

  Future<void> register(DBusClient bus) async {
    await bus.registerObject(_root);
    await bus.registerObject(_service);
    await bus.registerObject(_characteristic);
  }

  Future<void> unregister(DBusClient bus) async {
    for (final o in [_characteristic, _service, _root]) {
      try {
        await bus.unregisterObject(o);
      } catch (_) {}
    }
  }
}

class _GattObject extends DBusObject {
  _GattObject(super.path, this.interface, this.properties, {this.readValue});

  final String interface;
  final Map<String, DBusValue> properties;
  final List<int>? readValue;

  @override
  Map<String, Map<String, DBusValue>> get interfacesAndProperties => {interface: properties};

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      interface == this.interface
          ? DBusGetAllPropertiesResponse(properties)
          : DBusMethodErrorResponse.unknownInterface();

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    final value = interface == this.interface ? properties[name] : null;
    return value == null
        ? DBusMethodErrorResponse.unknownProperty()
        : DBusGetPropertyResponse(value);
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    final value = readValue;
    if (methodCall.interface == 'org.bluez.GattCharacteristic1' &&
        methodCall.name == 'ReadValue' &&
        value != null) {
      var offset = 0;
      final options = methodCall.values.isNotEmpty ? methodCall.values.first : null;
      if (options is DBusDict) {
        final o = options.children[const DBusString('offset')];
        if (o is DBusVariant && o.value is DBusUint16) offset = (o.value as DBusUint16).value;
      }
      return DBusMethodSuccessResponse(
          [DBusArray.byte(offset < value.length ? value.sublist(offset) : const [])]);
    }
    return DBusMethodErrorResponse.unknownMethod();
  }
}
