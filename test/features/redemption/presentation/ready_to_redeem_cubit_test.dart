import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/follow_pairing.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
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
      followPairing: FollowPairing(repository),
      order: sampleOrder,
      heartbeat: const Duration(milliseconds: 10),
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

  test('searches for the operator and tells the server that the device is '
      'still in the redemption (HU38 criterion 1, RN40A)', () async {
    final ready = cubit();

    await ready.start();
    await Future<void>.delayed(const Duration(milliseconds: 35));
    await ready.close();
    final touches = repository.touchedPresences;
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(ready.state.stage, PairingStage.searching);
    expect(touches, greaterThanOrEqualTo(2));
    expect(repository.touchedPresences, touches);
  });

  test('confirms the pairing of the operator and shows it as paired (HU38 '
      'criteria 3 and 4)', () async {
    final ready = cubit();
    await ready.start();

    repository.pairings.add(pairingWith());
    await pumpEventQueue();

    expect(repository.acknowledgedPairings, 1);
    expect(ready.state.stage, PairingStage.pairing);
    expect(ready.state.operatorName, 'João P.');

    repository.pairings.add(pairingWith(acknowledged: true));
    await pumpEventQueue();

    expect(repository.acknowledgedPairings, 1);
    expect(ready.state.stage, PairingStage.paired);
    await ready.close();
  });

  test('when the operator leaves, tells it and searches again (HU38 '
      'criterion 7)', () async {
    final ready = cubit();
    await ready.start();

    repository.pairings.add(pairingWith(acknowledged: true));
    await pumpEventQueue();
    repository.pairings.add(pairingWith(operatorId: null));
    await pumpEventQueue();

    expect(ready.state.stage, PairingStage.searching);
    expect(ready.state.operatorName, isNull);
    expect(ready.state.notice, 'João P. saiu do resgate. Nada foi debitado.');
    await ready.close();
  });

  test('releases an operator silent for more than 10 seconds (HU38 '
      'criterion 8)', () async {
    final ready = cubit();
    await ready.start();

    repository.pairings.add(
      pairingWith(
        acknowledged: true,
        customerAhead: const Duration(seconds: 11),
      ),
    );
    await pumpEventQueue();

    expect(repository.releasedPairings, 1);
    await ready.close();
  });

  test(
    'keeps the operator while the sent order waits for the confirmation',
    () async {
      final ready = cubit();
      await ready.start();

      repository.pairings.add(
        pairingWith(
          acknowledged: true,
          requested: true,
          customerAhead: const Duration(seconds: 30),
        ),
      );
      await pumpEventQueue();

      expect(repository.releasedPairings, 0);
      expect(ready.state.stage, PairingStage.paired);
      await ready.close();
    },
  );
}
