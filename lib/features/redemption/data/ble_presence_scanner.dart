import 'dart:async';

import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:conecta/features/redemption/data/bluetooth_power.dart';
import 'package:conecta/features/redemption/domain/presence_scanner.dart';
import 'package:conecta/features/redemption/domain/presence_sighting.dart';
import 'package:conecta/features/redemption/domain/presence_uuid.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';

class BlePresenceScanner implements PresenceScanner {
  const BlePresenceScanner(
    this._manager, {
    this._timeout = const Duration(seconds: 5),
  });

  final CentralManager _manager;
  final Duration _timeout;

  @override
  Stream<PresenceSighting> scan() {
    StreamSubscription<DiscoveredEventArgs>? discovery;
    late final StreamController<PresenceSighting> controller;

    Future<void> start() async {
      try {
        await waitForBluetooth(_manager, _timeout);
      } on BluetoothUnavailable catch (error) {
        controller.addError(error);

        return;
      }

      discovery = _manager.discovered.listen((event) {
        for (final uuid in event.advertisement.serviceUUIDs) {
          if (PresenceUuid.decode('$uuid') case final token?) {
            controller.add(PresenceSighting(token: token, rssi: event.rssi));
          }
        }
      });
      await _manager.startDiscovery();
    }

    controller = StreamController(
      onListen: start,
      onCancel: () async {
        if (discovery case final subscription?) {
          await subscription.cancel();
          await _manager.stopDiscovery();
        }
      },
    );

    return controller.stream;
  }
}
