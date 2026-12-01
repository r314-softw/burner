import 'nearby_radio.dart';

/// Web: Web Bluetooth can't advertise and can't passively read advertisement
/// data without an experimental flag, so Nearby is app-only.
NearbyRadio createRadio() => UnsupportedRadio();

class UnsupportedRadio implements NearbyRadio {
  @override
  bool get canAdvertise => false;

  @override
  bool get canScan => false;

  @override
  Future<RadioStatus> prepare({required bool advertise}) async => RadioStatus.unsupported;

  @override
  Future<void> turnOn() async {}

  @override
  Future<void> startAdvertising(String beaconId) async =>
      throw UnsupportedError('Nearby needs the Burner app for Ubuntu or Android.');

  @override
  Future<void> stopAdvertising() async {}

  @override
  Stream<RadioSighting> scan() => const Stream.empty();

  @override
  Future<void> stopScan() async {}
}
