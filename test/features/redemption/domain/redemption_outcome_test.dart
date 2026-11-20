import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const refused = RedemptionOutcome(
    status: RedemptionStatus.refused,
    reason: 'refused',
  );

  test('two outcomes with the same status and reason are equal', () {
    const same = RedemptionOutcome(
      status: RedemptionStatus.refused,
      reason: 'refused',
    );

    expect(refused, same);
    expect(refused.hashCode, same.hashCode);
  });

  test('a different status or reason makes another outcome', () {
    expect(
      refused,
      isNot(
        const RedemptionOutcome(
          status: RedemptionStatus.cancelled,
          reason: 'refused',
        ),
      ),
    );
    expect(
      refused,
      isNot(
        const RedemptionOutcome(
          status: RedemptionStatus.refused,
          reason: 'cancelled',
        ),
      ),
    );
  });
}
