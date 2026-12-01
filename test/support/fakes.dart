import 'dart:async';

import 'package:burner/config/firebase_config.dart';
import 'package:burner/nearby/device_identity.dart';
import 'package:burner/nearby/nearby_radio.dart';
import 'package:burner/nearby/nearby_service.dart';
import 'package:burner/services/auth_service.dart';
import 'package:burner/services/firestore_client.dart';
import 'package:burner/services/share_intake.dart';
import 'package:http/http.dart' as http;

/// Bluetooth radio driven by the test.
class FakeRadio implements NearbyRadio {
  FakeRadio({
    this.status = RadioStatus.ready,
    this.canAdvertise = true,
    this.canScan = true,
    this.canPick = false,
  });

  RadioStatus status;
  @override
  final bool canAdvertise;
  @override
  final bool canScan;
  @override
  final bool canPick;

  /// What [pick] returns (the browser chooser's result).
  RadioSighting? picked;
  bool failAdvertising = false;

  @override
  Future<RadioSighting?> pick() async => picked;

  String? advertising;
  final sightings = StreamController<RadioSighting>.broadcast();

  @override
  Future<RadioStatus> prepare({required bool advertise}) async => status;

  @override
  Future<void> turnOn() async => status = RadioStatus.ready;

  @override
  Future<void> startAdvertising(String beaconId) async {
    if (failAdvertising) throw StateError('advertising failed');
    advertising = beaconId;
  }

  @override
  Future<void> stopAdvertising() async => advertising = null;

  @override
  Stream<RadioSighting> scan() => sightings.stream;

  @override
  Future<void> stopScan() async {}
}

/// Extra services BurnerApp needs, wired to [client].
({ShareIntake shareIntake, NearbyService nearby, NearbyRadio radio, DeviceIdentity identity})
    appExtras(FirebaseConfig config, AuthService auth, http.Client client) => (
          shareIntake: ShareIntake(isAndroid: false),
          nearby: NearbyService(auth: auth, firestore: FirestoreClient(config, auth.idToken, client: client)),
          radio: FakeRadio(canAdvertise: false, canScan: false),
          identity: DeviceIdentity(platform: 'linux'),
        );
