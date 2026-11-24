import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late FakePresenceBeacon beacon;

  ReadyToRedeemCubit cubit({Exception? beaconFailure, Exception? failure}) {
    repository = FakeRedemptionRepository(failure: failure);
    beacon = FakePresenceBeacon(failure: beaconFailure);

    return ReadyToRedeemCubit(
      becomeVisible: BecomeVisible(repository, beacon),
      order: sampleOrder,
    );
  }

  test('becomes visible with the name and the points of the customer '
      '(HU29 criterion 1)', () async {
    final ready = cubit();

    await ready.start();

    expect(ready.state.presence, samplePresence);
    expect(ready.state.failure, isNull);
    expect(repository.publishedOrders, [sampleOrder]);
  });

  test(
    'stops being visible when the screen closes (HU29 criterion 2)',
    () async {
      final ready = cubit();

      await ready.start();
      await ready.close();

      expect(beacon.stopped, 1);
      expect(repository.withdrawn, 1);
    },
  );

  test('asks to turn the Bluetooth on', () async {
    final ready = cubit(beaconFailure: const BluetoothUnavailable());

    await ready.start();

    expect(ready.state.presence, isNull);
    expect(ready.state.failure, ReadyFailure.bluetoothOff);
  });

  test('tells when the server is not reachable', () async {
    final ready = cubit(failure: Exception('offline'));

    await ready.start();

    expect(ready.state.failure, ReadyFailure.offline);
  });

  test('tries again after a failure', () async {
    final ready = cubit(beaconFailure: const BluetoothUnavailable());

    await ready.start();
    beacon.failure = null;
    await ready.start();

    expect(ready.state.presence, samplePresence);
    expect(ready.state.failure, isNull);
  });

  test('clears the failure while it tries again', () async {
    final ready = cubit(beaconFailure: const BluetoothUnavailable());
    final failures = <ReadyFailure?>[];

    await ready.start();
    final subscription = ready.stream.listen(
      (state) => failures.add(state.failure),
    );
    await ready.start();
    await pumpEventQueue();
    await subscription.cancel();

    expect(failures.first, isNull);
  });
}
