import 'package:conecta/core/domain/discount.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/catalog_fakes.dart';

void main() {
  final validUntil = DateTime.utc(2026, 11, 30, 12);

  Discount discount({DateTime? usedAt}) {
    return Discount(
      id: 'discount-1',
      type: discountType(fuel('Gasolina comum', '6.29')),
      amount: Decimal.fromInt(20),
      earnedAt: DateTime.utc(2026, 10, 31, 12),
      validUntil: validUntil,
      usedAt: usedAt,
    );
  }

  test('is available until the end of the validity (RN31)', () {
    final justBefore = validUntil.subtract(const Duration(seconds: 1));

    expect(discount().isAvailable(justBefore), isTrue);
    expect(discount().isExpired(justBefore), isFalse);
  });

  test('expires when the validity ends (RN31)', () {
    expect(discount().isExpired(validUntil), isTrue);
    expect(discount().isAvailable(validUntil), isFalse);
  });

  test('is not available after its use', () {
    final used = discount(usedAt: DateTime.utc(2026, 11, 2));

    expect(used.isAvailable(DateTime.utc(2026, 11, 3)), isFalse);
  });
}
