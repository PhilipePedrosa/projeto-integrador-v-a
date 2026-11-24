import 'package:conecta/core/domain/fuel_volume.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/wallet_fakes.dart';

void main() {
  final now = DateTime(2026, 11, 12, 20);
  final everyFiveHundredLiters = discountType(
    gasoline,
    amount: '50',
    milestone: '500',
  );
  final ethanolDiscount = discountType(ethanol);

  StoreCubit cubit({Wallet? wallet, FakeWalletRepository? walletRepository}) {
    return StoreCubit(
      getProducts: GetProducts(
        FakeCatalogRepository(
          [],
          [product('Boné', '250')],
          [everyTwoHundredLiters, everyFiveHundredLiters, ethanolDiscount],
        ),
      ),
      getDiscountTypes: GetDiscountTypes(
        FakeCatalogRepository([], [], [
          everyTwoHundredLiters,
          everyFiveHundredLiters,
          ethanolDiscount,
        ]),
      ),
      walletRepository:
          walletRepository ?? FakeWalletRepository(stored: wallet),
      now: () => now,
    );
  }

  test('starts loading and then shows the products of the store', () async {
    final store = cubit();

    expect(store.state.products, isNull);

    store.load();
    await pumpEventQueue();

    expect(store.state.products?.single.name, 'Boné');

    await store.close();
  });

  test('tells the liters missing for the next discount of each type '
      '(criterion 1)', () async {
    final store = cubit(
      wallet: Wallet(
        points: Decimal.zero,
        fuelVolumes: [FuelVolume(fuel: gasoline, liters: Decimal.parse('291'))],
        discounts: const [],
      ),
    )..load();
    await pumpEventQueue();

    expect(store.state.progress.map((item) => (item.type, item.litersToNext)), [
      (everyTwoHundredLiters, Decimal.parse('109')),
      (everyFiveHundredLiters, Decimal.parse('209')),
      (ethanolDiscount, Decimal.parse('200')),
    ]);
    expect(store.state.progress.first.fraction, closeTo(91 / 200, 0.0001));

    await store.close();
  });

  test('lists only the discounts available now (criterion 2)', () async {
    final store = cubit(wallet: sampleWallet)..load();
    await pumpEventQueue();

    expect(store.state.points, Decimal.parse('248.50'));
    expect(store.state.availableDiscounts, [sampleWallet.discounts.first]);

    await store.close();
  });

  test('refreshes the wallet when the store opens', () async {
    final repository = FakeWalletRepository()..remoteWallet = sampleWallet;
    final store = cubit(walletRepository: repository)..load();
    await pumpEventQueue();

    expect(repository.synchronizations, 1);
    expect(store.state.points, Decimal.parse('248.50'));

    await store.close();
  });

  test('keeps the stored wallet when the device is offline', () async {
    final store = cubit(
      walletRepository: FakeWalletRepository(
        stored: sampleWallet,
        offline: true,
      ),
    )..load();
    await pumpEventQueue();

    expect(store.state.points, Decimal.parse('248.50'));

    await store.close();
  });

  test('shows no discount before the wallet arrives', () async {
    final store = cubit()..load();
    await pumpEventQueue();

    expect(store.state.points, isNull);
    expect(store.state.availableDiscounts, isEmpty);
    expect(store.state.progress, hasLength(3));

    await store.close();
  });

  test('keeps the order that the customer builds with products and '
      'discounts, and clears it (HU37 criterion 2)', () async {
    final store = cubit(wallet: sampleWallet)..load();
    await pumpEventQueue();
    final cap = product('Boné', '250');
    final discount = store.state.availableDiscounts.single;

    store
      ..changeQuantity(cap, 2)
      ..changeQuantity(cap, -1)
      ..toggle(discount);

    expect(store.state.order.quantityOf(cap), 1);
    expect(store.state.order.discounts.single.id, discount.id);
    expect(store.state.order.total, Decimal.fromInt(250));
    expect(store.state.exceedsBalance, isTrue);

    store.clearOrder();

    expect(store.state.order.isEmpty, isTrue);

    await store.close();
  });
}
