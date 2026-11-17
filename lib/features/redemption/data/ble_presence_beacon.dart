import 'dart:async';

import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:conecta/features/redemption/domain/presence_beacon.dart';
import 'package:conecta/features/redemption/domain/presence_uuid.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';

class BlePresenceBeacon implements PresenceBeacon {
  const BlePresenceBeacon(
    this._manager, {
    this._timeout = const Duration(seconds: 5),
  });

  final PeripheralManager _manager;
  final Duration _timeout;

  @override
  Future<void> start(String token) async {
    await _poweredOn();
    await _manager.startAdvertising(
      Advertisement(
        serviceUUIDs: [UUID.fromString(PresenceUuid.encode(token))],
      ),
    );
  }

  @override
  Future<void> stop() => _manager.stopAdvertising();

  Future<void> _poweredOn() async {
    if (_manager.state == BluetoothLowEnergyState.poweredOn) {
      return;
    }

    try {
      final changed = await _manager.stateChanged
          .firstWhere((event) => event.state != BluetoothLowEnergyState.unknown)
          .timeout(_timeout);

      if (changed.state != BluetoothLowEnergyState.poweredOn) {
        throw const BluetoothUnavailable();
      }
    } on TimeoutException {
      throw const BluetoothUnavailable();
    }
  }
}
