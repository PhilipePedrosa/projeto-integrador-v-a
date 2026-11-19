import 'dart:async';

import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:conecta/features/redemption/data/ble_presence_scanner.dart';
import 'package:conecta/features/redemption/domain/presence_sighting.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCentralManager extends Mock implements CentralManager {}

class MockPeripheral extends Mock implements Peripheral {}

void main() {
  late MockCentralManager manager;
  late StreamController<DiscoveredEventArgs> discovered;
  late StreamController<BluetoothLowEnergyStateChangedEventArgs> states;

  setUp(() {
    manager = MockCentralManager();
    discovered = StreamController.broadcast();
    states = StreamController.broadcast();
    when(() => manager.discovered).thenAnswer((_) => discovered.stream);
    when(() => manager.stateChanged).thenAnswer((_) => states.stream);
    when(() => manager.startDiscovery(serviceUUIDs: any(named: 'serviceUUIDs')))
        .thenAnswer((_) async {});
    when(() => manager.stopDiscovery()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await discovered.close();
    await states.close();
  });

  DiscoveredEventArgs advertisement(List<String> uuids, int rssi) {
    return DiscoveredEventArgs(
      MockPeripheral(),
      rssi,
      Advertisement(
        serviceUUIDs: [for (final uuid in uuids) UUID.fromString(uuid)],
      ),
    );
  }

  test('reads the identifiers of the Conecta with the signal (sd21)', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.poweredOn);
    final sightings = <PresenceSighting>[];

    final subscription = BlePresenceScanner(manager)
        .scan()
        .listen(sightings.add);
    await pumpEventQueue();
    discovered
      ..add(advertisement(['c0ec7a00-aaaa-aaaa-aaaa-aaaaaaaaaaaa'], -58))
      ..add(advertisement(['0000180f-0000-1000-8000-00805f9b34fb'], -40));
    await pumpEventQueue();
    await subscription.cancel();

    expect(sightings.single.token, 'aaaaaaaaaaaaaaaaaaaaaaaa');
    expect(sightings.single.rssi, -58);
    verify(() => manager.startDiscovery()).called(1);
    verify(() => manager.stopDiscovery()).called(1);
  });

  test('tells that the Bluetooth is off', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.poweredOff);

    await expectLater(
      BlePresenceScanner(manager).scan(),
      emitsError(isA<BluetoothUnavailable>()),
    );
    verifyNever(() => manager.startDiscovery());
  });

  test('waits for the Bluetooth to turn on', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.unknown);

    final subscription = BlePresenceScanner(manager).scan().listen((_) {});
    await pumpEventQueue();
    states.add(
      BluetoothLowEnergyStateChangedEventArgs(
        BluetoothLowEnergyState.poweredOn,
      ),
    );
    await pumpEventQueue();
    await subscription.cancel();

    verify(() => manager.startDiscovery()).called(1);
  });

  test('gives up when the Bluetooth does not answer in time', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.unknown);

    await expectLater(
      BlePresenceScanner(
        manager,
        timeout: const Duration(milliseconds: 10),
      ).scan(),
      emitsError(isA<BluetoothUnavailable>()),
    );
  });
}
