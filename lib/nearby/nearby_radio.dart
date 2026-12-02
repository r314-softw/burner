import 'nearby_radio_web.dart'
    if (dart.library.io) 'nearby_radio_native.dart' as platform;

/// Whether Bluetooth can be used right now.
enum RadioStatus {
  ready,

  /// The adapter is off; the user can turn it on.
  off,

  /// The user denied the Bluetooth permission.
  denied,

  /// No adapter, or this platform can't do it (web).
  unsupported,
}

/// A Peteca beacon heard during a scan.
class RadioSighting {
  const RadioSighting({required this.beaconId, required this.rssi});

  final String beaconId;

  /// Signal strength in dBm (closer to 0 = closer device).
  final int rssi;
}

/// Bluetooth LE used only for discovery: broadcast our beacon id, and hear
/// other devices' ids. No connections and no file data go over Bluetooth.
///
/// Implementations: Android (flutter_blue_plus + flutter_ble_peripheral),
/// Linux (flutter_blue_plus + BlueZ advertising); web is unsupported.
abstract class NearbyRadio {
  /// Whether this platform can broadcast a beacon ("be visible").
  bool get canAdvertise;

  /// Whether this platform can scan for beacons in the background.
  bool get canScan;

  /// Whether the user can pick one nearby device from a system chooser
  /// (Web Bluetooth in Chrome/Edge). See [pick].
  bool get canPick;

  /// Current availability; may ask for permissions on Android.
  Future<RadioStatus> prepare({required bool advertise});

  /// Asks the OS to turn Bluetooth on, where that's possible (Android).
  Future<void> turnOn();

  Future<void> startAdvertising(String beaconId);
  Future<void> stopAdvertising();

  /// Sightings of Peteca beacons, one event per advertisement heard.
  Stream<RadioSighting> scan();
  Future<void> stopScan();

  /// Opens the system Bluetooth chooser filtered to Peteca devices, connects
  /// to the chosen one and reads its beacon id over GATT. Null if the user
  /// cancelled. Only when [canPick].
  Future<RadioSighting?> pick();
}

/// The radio for the current platform.
NearbyRadio createNearbyRadio() => platform.createRadio();
