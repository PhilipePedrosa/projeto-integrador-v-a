import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/fuel_volume.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/catalog_fakes.dart';

void main() {
  final now = DateTime.utc(2026, 11, 9, 22);
  final gasoline = fuel('Gasolina comum', '6.29');
  final ethanol = fuel('Etanol', '4.39');

  Discount discount({required DateTime validUntil, DateTime? usedAt}) {
    return Discount(
      id: 'discount-1',
      type: discountType(gasoline),
      amount: Decimal.fromInt(20),
      earnedAt: DateTime.utc(2026, 10, 1),
      validUntil: validUntil,
      usedAt: usedAt,
    );
  }

  final wallet = Wallet(
    points: Decimal.parse('248.50'),
    fuelVolumes: [
      FuelVolume(fuel: gasoline, liters: Decimal.parse('252.80')),
      FuelVolume(fuel: ethanol, liters: Decimal.parse('38.20')),
    ],
    discounts: const [],
  );

  test('adds the liters of every fuel as the total liters (RN28)', () {
    expect(wallet.totalLiters(), Decimal.parse('291.00'));
  });

  test('has no liters without refuelings', () {
    expect(
      Wallet(
        points: Decimal.zero,
        fuelVolumes: const [],
        discounts: const [],
      ).totalLiters(),
      Decimal.zero,
    );
  });

  test('keeps the liters of each fuel apart (RN28)', () {
    expect(wallet.litersOf(ethanol), Decimal.parse('38.20'));
    expect(wallet.litersOf(fuel('Diesel', '5.99')), Decimal.zero);
  });

  test('lists only the discounts not used and not expired (RN31)', () {
    final available = discount(validUntil: DateTime.utc(2026, 12, 1));
    final wallet = Wallet(
      points: Decimal.zero,
      fuelVolumes: const [],
      discounts: [
        available,
        discount(validUntil: DateTime.utc(2026, 11, 1)),
        discount(
          validUntil: DateTime.utc(2026, 12, 1),
          usedAt: DateTime.utc(2026, 11, 5),
        ),
      ],
    );

    expect(wallet.availableDiscounts(now), [available]);
  });
}
