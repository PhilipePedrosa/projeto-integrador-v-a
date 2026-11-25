import 'package:conecta/features/redemption/domain/follow_pairing.dart';
import 'package:conecta/features/redemption/domain/pair_with_customer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;

  setUp(() => repository = FakeRedemptionRepository());

  test('the operator pairs, renews and undoes the pairing with the '
      'customer (HU38 criteria 3, 7 and 8)', () async {
    final operator = joao.withAccessToken('token-of-joao');
    final pairing = PairWithCustomer(repository);

    await pairing.pair(operator, mariaToken);
    await pairing.touch(operator, mariaToken);
    await pairing.unpair(operator, mariaToken);

    expect(repository.paired, [('token-of-joao', mariaToken)]);
    expect(repository.touchedPairings, [mariaToken]);
    expect(repository.unpaired, [('token-of-joao', mariaToken)]);
  });

  test('the customer confirms, renews and releases the pairing (HU38 '
      'criteria 4 and 8)', () async {
    final pairing = FollowPairing(repository);

    await pairing.acknowledge();
    await pairing.touch();
    await pairing.release();

    expect(repository.acknowledgedPairings, 1);
    expect(repository.touchedPresences, 1);
    expect(repository.releasedPairings, 1);
  });

  test('both follow the same presence', () async {
    final seen = FollowPairing(repository).watch(mariaToken).first;
    final operatorSide = PairWithCustomer(repository).watch(mariaToken).first;
    repository.pairings.add(pairingWith());

    expect((await seen)!.operatorName, 'João P.');
    expect((await operatorSide)!.isPaired, isTrue);
  });
}
