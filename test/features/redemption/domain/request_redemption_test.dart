import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late RequestRedemption request;

  setUp(() {
    repository = FakeRedemptionRepository();
    request = RequestRedemption(repository);
  });

  test('sends the items to the customer in the name of the chosen operator '
      '(HU31 criterion 1, HU33 criterion 2)', () async {
    final cart = const RedemptionCart().withQuantity(
      product('Lavagem simples', '80'),
      1,
    );

    final id = await request.send(
      joao.withAccessToken('token-of-joao'),
      mariaToken,
      cart,
    );

    expect(id, 'redemption-1');
    expect(repository.requests, [('token-of-joao', mariaToken, cart)]);
  });

  test('cancels the pending redemption (HU31 criterion 3)', () async {
    await request.cancel(joao, 'redemption-1');

    expect(repository.cancelled, [(null, 'redemption-1')]);
  });

  test('follows the outcome of the redemption', () async {
    final outcome = request.watch('redemption-1').first;

    repository.outcomes.add(
      const RedemptionOutcome(status: RedemptionStatus.cancelled),
    );

    expect((await outcome).status, RedemptionStatus.cancelled);
  });
}
