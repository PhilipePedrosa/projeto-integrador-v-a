import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final noon = DateTime.utc(2026, 11, 25, 12);

  PresencePairing pairing({
    required Duration customer,
    Duration? operator,
    String? operatorId = 'op-joao',
  }) {
    return PresencePairing(
      operatorId: operatorId,
      customerSeenAt: noon.add(customer),
      operatorSeenAt: operator == null ? null : noon.add(operator),
    );
  }

  test('is paired while the presence has an operator', () {
    expect(pairing(customer: Duration.zero).isPaired, isTrue);
    expect(
      pairing(customer: Duration.zero, operatorId: null).isPaired,
      isFalse,
    );
  });

  test('takes the operator as silent after more than 10 seconds without a '
      'sign, by the clock of the server (HU38 criterion 8, RN40A)', () {
    expect(
      pairing(
        customer: const Duration(seconds: 11),
        operator: Duration.zero,
      ).operatorSilent,
      isTrue,
    );
    expect(
      pairing(
        customer: const Duration(seconds: 10),
        operator: Duration.zero,
      ).operatorSilent,
      isFalse,
    );
  });

  test('takes the customer as silent after more than 10 seconds without a '
      'sign (HU38 criterion 8, RN40A)', () {
    expect(
      pairing(
        customer: Duration.zero,
        operator: const Duration(seconds: 11),
      ).customerSilent,
      isTrue,
    );
    expect(
      pairing(
        customer: Duration.zero,
        operator: const Duration(seconds: 3),
      ).customerSilent,
      isFalse,
    );
  });

  test('nobody is silent before the operator pairs', () {
    final presence = pairing(customer: Duration.zero, operatorId: null);

    expect(presence.operatorSilent, isFalse);
    expect(presence.customerSilent, isFalse);
  });
}
