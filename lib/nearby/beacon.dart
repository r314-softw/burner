import 'dart:math';
import 'dart:typed_data';

/// The Bluetooth LE advertisement Burner broadcasts while "visible nearby".
///
/// It carries nothing but a random, short-lived beacon id in the manufacturer
/// data. No name, email or file information goes over the air: a sender that
/// hears the id looks up the device in Firestore (`nearby/{id}`), which only
/// signed-in users can read, one id at a time, and never by listing.
///
/// Layout (15 bytes after the 2-byte company id):
/// ```
/// 0x42 0x52   magic "BR"
/// 0x01        protocol version
/// 12 bytes    beacon id (random)
/// ```
/// With the flags field that's 22 of the 31 bytes a legacy advertisement
/// allows, so it works on every BLE 4.x adapter.
class BeaconPayload {
  const BeaconPayload._();

  /// Bluetooth SIG company id 0xFFFF: "reserved for internal use / testing".
  /// Burner has no assigned id; 0xFFFF plus the magic prefix keeps scans
  /// specific enough.
  static const manufacturerId = 0xFFFF;
  static const magic = [0x42, 0x52];
  static const version = 0x01;
  static const idBytes = 12;

  /// GATT service a browser (Web Bluetooth) connects to after picking a
  /// device in Chrome's chooser, since browsers can't read advertisement data.
  /// Its one characteristic returns the raw beacon id bytes (read-only).
  static const gattService = 'b0f3c6a1-6e8d-4c55-9a1e-3b2f1e7d9a01';
  static const gattBeaconCharacteristic = 'b0f3c6a1-6e8d-4c55-9a1e-3b2f1e7d9a02';

  /// Hex string of the id: also the Firestore document id (`nearby/{id}`).
  static final idPattern = RegExp('^[0-9a-f]{${idBytes * 2}}\$');

  /// Prefix that scan filters match on (magic + version).
  static List<int> get filterPrefix => [...magic, version];

  static final Random _random = Random.secure();

  /// A fresh random beacon id as hex.
  static String newId([Random? random]) {
    final r = random ?? _random;
    return [
      for (var i = 0; i < idBytes; i++) r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  /// Manufacturer data bytes to advertise for [beaconId] (hex).
  static Uint8List encode(String beaconId) {
    if (!idPattern.hasMatch(beaconId)) {
      throw ArgumentError.value(beaconId, 'beaconId', 'must be ${idBytes * 2} hex chars');
    }
    final bytes = Uint8List(filterPrefix.length + idBytes)..setAll(0, filterPrefix);
    for (var i = 0; i < idBytes; i++) {
      bytes[filterPrefix.length + i] = int.parse(beaconId.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return bytes;
  }

  /// Raw id bytes, as served on [gattBeaconCharacteristic].
  static Uint8List rawId(String beaconId) =>
      Uint8List.fromList(encode(beaconId).sublist(filterPrefix.length));

  /// Beacon id from the GATT characteristic value, or null if malformed.
  static String? fromIdBytes(List<int> bytes) {
    if (bytes.length != idBytes) return null;
    return [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
  }

  /// Beacon id from received manufacturer data, or null if it isn't ours.
  static String? decode(List<int> data) {
    final prefix = filterPrefix;
    if (data.length < prefix.length + idBytes) return null;
    for (var i = 0; i < prefix.length; i++) {
      if (data[i] != prefix[i]) return null;
    }
    return [
      for (final b in data.sublist(prefix.length, prefix.length + idBytes))
        b.toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}
