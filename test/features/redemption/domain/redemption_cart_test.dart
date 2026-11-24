import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/redemption_fakes.dart';

void main() {
  final wash = product('Lavagem simples', '80');
  final coffee = product('Café expresso', '20');

  test('starts empty, without points', () {
    const cart = RedemptionCart();

    expect(cart.isEmpty, isTrue);
    expect(cart.total, Decimal.zero);
  });

  test('adds up the points of the products times the quantities (RF26)', () {
    final cart = const RedemptionCart()
        .withQuantity(wash, 1)
        .withQuantity(coffee, 2);

    expect(cart.quantityOf(coffee), 2);
    expect(cart.total, Decimal.fromInt(120));
    expect(cart.isEmpty, isFalse);
  });

  test('exceeds the balance only when the total passes it (RN38A)', () {
    final cart = const RedemptionCart().withQuantity(wash, 3);

    expect(cart.exceeds(Decimal.fromInt(240)), isFalse);
    expect(cart.exceeds(Decimal.parse('239.99')), isTrue);
  });

  test('a discount adds no points', () {
    final cart = const RedemptionCart().toggle(gasolineDiscount);

    expect(cart.discounts, [gasolineDiscount]);
    expect(cart.total, Decimal.zero);
    expect(cart.isEmpty, isFalse);
  });

  test('takes out a product with no unit and a discount touched again', () {
    final cart = const RedemptionCart()
        .withQuantity(wash, 1)
        .toggle(gasolineDiscount)
        .withQuantity(wash, 0)
        .toggle(gasolineDiscount);

    expect(cart.isEmpty, isTrue);
    expect(cart.quantityOf(wash), 0);
  });

  test('keeps the quantity from becoming negative', () {
    final cart = const RedemptionCart().withQuantity(wash, -1);

    expect(cart.quantityOf(wash), 0);
  });
}
