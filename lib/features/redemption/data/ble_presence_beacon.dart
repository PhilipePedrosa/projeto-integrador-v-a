import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:conecta/features/redemption/data/bluetooth_power.dart';
import 'package:conecta/features/redemption/domain/presence_beacon.dart';
import 'package:conecta/features/redemption/domain/presence_uuid.dart';

class BlePresenceBeacon implements PresenceBeacon {
  const BlePresenceBeacon(
    this._manager, {
    this._timeout = const Duration(seconds: 5),
  });

  final PeripheralManager _manager;
  final Duration _timeout;

  @override
  Future<void> start(String token) async {
    await waitForBluetooth(_manager, _timeout);
    await _manager.startAdvertising(
      Advertisement(
        serviceUUIDs: [UUID.fromString(PresenceUuid.encode(token))],
      ),
    );
  }

  @override
  Future<void> stop() => _manager.stopAdvertising();
}
