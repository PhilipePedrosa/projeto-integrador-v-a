import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/catalog_fakes.dart';

void main() {
  final gasoline = fuel('Gasolina comum', '6.29');

  test('tells how many liters are missing for the next discount '
      '(HU15 criterion 1, RN29)', () {
    final type = discountType(gasoline);

    expect(type.litersToNext(Decimal.parse('291.00')), Decimal.parse('109'));
  });

  test('asks for a whole milestone right after a discount is earned', () {
    final type = discountType(gasoline);

    expect(type.litersToNext(Decimal.parse('400')), Decimal.parse('200'));
    expect(type.litersToNext(Decimal.zero), Decimal.parse('200'));
  });
}
