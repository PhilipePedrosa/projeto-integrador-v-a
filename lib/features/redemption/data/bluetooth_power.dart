import 'dart:async';

import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';

Future<void> waitForBluetooth(
  BluetoothLowEnergyManager manager,
  Duration timeout,
) async {
  var state = manager.state;

  if (state == BluetoothLowEnergyState.unknown) {
    try {
      state =
          (await manager.stateChanged
                  .firstWhere(
                    (event) => event.state != BluetoothLowEnergyState.unknown,
                  )
                  .timeout(timeout))
              .state;
    } on TimeoutException {
      throw const BluetoothUnavailable();
    }
  }

  if (state != BluetoothLowEnergyState.poweredOn) {
    throw const BluetoothUnavailable();
  }
}
