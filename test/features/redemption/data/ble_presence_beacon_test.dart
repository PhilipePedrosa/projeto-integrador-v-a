import 'dart:async';

import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:conecta/features/redemption/data/ble_presence_beacon.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPeripheralManager extends Mock implements PeripheralManager {}

void main() {
  late MockPeripheralManager manager;
  late StreamController<BluetoothLowEnergyStateChangedEventArgs> states;

  setUpAll(() => registerFallbackValue(Advertisement()));

  setUp(() {
    manager = MockPeripheralManager();
    states = StreamController.broadcast();
    when(() => manager.stateChanged).thenAnswer((_) => states.stream);
    when(() => manager.startAdvertising(any())).thenAnswer((_) async {});
    when(() => manager.stopAdvertising()).thenAnswer((_) async {});
  });

  tearDown(() => states.close());

  test('announces only the service UUID that carries the identifier '
      '(RN42)', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.poweredOn);

    await BlePresenceBeacon(manager).start('0123456789abcdef01234567');

    final advertisement =
        verify(() => manager.startAdvertising(captureAny())).captured.single
            as Advertisement;

    expect(advertisement.name, isNull);
    expect(advertisement.serviceUUIDs, [
      UUID.fromString('c0ec7a00-0123-4567-89ab-cdef01234567'),
    ]);
  });

  test('waits for the Bluetooth to turn on', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.unknown);

    final started = BlePresenceBeacon(manager)
        .start('0123456789abcdef01234567');
    await pumpEventQueue();
    states.add(
      BluetoothLowEnergyStateChangedEventArgs(
        BluetoothLowEnergyState.poweredOn,
      ),
    );
    await started;

    verify(() => manager.startAdvertising(any())).called(1);
  });

  test('tells that the Bluetooth is off', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.unknown);

    final started = BlePresenceBeacon(manager)
        .start('0123456789abcdef01234567');
    await pumpEventQueue();
    states.add(
      BluetoothLowEnergyStateChangedEventArgs(
        BluetoothLowEnergyState.poweredOff,
      ),
    );

    await expectLater(started, throwsA(isA<BluetoothUnavailable>()));
    verifyNever(() => manager.startAdvertising(any()));
  });

  test('gives up when the Bluetooth does not answer in time', () async {
    when(() => manager.state).thenReturn(BluetoothLowEnergyState.unknown);

    await expectLater(
      BlePresenceBeacon(
        manager,
        timeout: const Duration(milliseconds: 10),
      ).start('0123456789abcdef01234567'),
      throwsA(isA<BluetoothUnavailable>()),
    );
  });

  test('stops the announcement (HU29 criterion 2)', () async {
    await BlePresenceBeacon(manager).stop();

    verify(() => manager.stopAdvertising()).called(1);
  });
}
