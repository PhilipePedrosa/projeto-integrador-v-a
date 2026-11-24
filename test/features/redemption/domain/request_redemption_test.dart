import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late RequestRedemption request;

  setUp(() {
    repository = FakeRedemptionRepository();
    request = RequestRedemption(repository);
  });

  test(
    'sends the order of the customer in the name of the chosen operator, '
    'without choosing the items (HU37 criterion 6, HU33 criterion 2)',
    () async {
      final id = await request.send(
        joao.withAccessToken('token-of-joao'),
        mariaToken,
      );

      expect(id, 'redemption-1');
      expect(repository.requests, [('token-of-joao', mariaToken)]);
    },
  );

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
