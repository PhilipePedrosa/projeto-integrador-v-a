import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late FakePresenceBeacon beacon;

  BecomeVisible becomeVisible({Exception? beaconFailure}) {
    repository = FakeRedemptionRepository();
    beacon = FakePresenceBeacon(failure: beaconFailure);

    return BecomeVisible(repository, beacon);
  }

  test('publishes the order and announces the temporary identifier that the '
      'server gives (HU29 criterion 1, HU37 criterion 4)', () async {
    final presence = await becomeVisible().start(sampleOrder);

    expect(presence, samplePresence);
    expect(repository.publishedOrders, [sampleOrder]);
    expect(beacon.started, [samplePresence.token]);
  });

  test('stops the announcement and invalidates the identifier '
      '(HU29 criterion 2)', () async {
    final visible = becomeVisible();

    await visible.start(sampleOrder);
    await visible.stop();

    expect(beacon.stopped, 1);
    expect(repository.withdrawn, 1);
  });

  test('invalidates the identifier when the Bluetooth is off', () async {
    final visible = becomeVisible(beaconFailure: const BluetoothUnavailable());

    await expectLater(
      visible.start(sampleOrder),
      throwsA(isA<BluetoothUnavailable>()),
    );
    expect(repository.withdrawn, 1);
  });
}
