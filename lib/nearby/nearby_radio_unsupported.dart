import 'nearby_radio.dart';

/// A platform without Bluetooth support (e.g. desktop targets Peteca doesn't
/// ship). Nearby still works between devices on the same account.
class UnsupportedRadio implements NearbyRadio {
  @override
  bool get canAdvertise => false;

  @override
  bool get canScan => false;

  @override
  bool get canPick => false;

  @override
  Future<RadioSighting?> pick() async => null;

  @override
  Future<RadioStatus> prepare({required bool advertise}) async => RadioStatus.unsupported;

  @override
  Future<void> turnOn() async {}

  @override
  Future<void> startAdvertising(String beaconId) async =>
      throw UnsupportedError('Nearby needs the Peteca app for Ubuntu or Android.');

  @override
  Future<void> stopAdvertising() async {}

  @override
  Stream<RadioSighting> scan() => const Stream.empty();

  @override
  Future<void> stopScan() async {}
}
