import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  late FakeCatalogRepository repository;

  setUp(() => repository = FakeCatalogRepository());

  FuelDraft draft({
    String name = 'Gasolina comum',
    String price = '6.49',
    String points = '1.50',
  }) {
    return FuelDraft(
      name: name,
      pricePerLiter: Decimal.parse(price),
      pointsPerLiter: Decimal.parse(points),
    );
  }

  test('saves the fuel with the trimmed name (RF24)', () async {
    await ManageCatalog(repository).saveFuel(draft(name: ' Etanol '));

    expect(repository.savedFuels.single.name, 'Etanol');
    expect(repository.savedFuels.single.pointsPerLiter, Decimal.parse('1.5'));
  });

  test('refuses a fuel without a name, with a price that is zero or negative '
      'or with negative points', () async {
    final manage = ManageCatalog(repository);

    for (final (invalid, field) in [
      (draft(name: ' '), FuelField.name),
      (draft(price: '0'), FuelField.pricePerLiter),
      (draft(price: '-6.49'), FuelField.pricePerLiter),
      (draft(points: '-1'), FuelField.pointsPerLiter),
    ]) {
      await expectLater(
        manage.saveFuel(invalid),
        throwsA(isA<InvalidFuelField>().having((e) => e.field, 'field', field)),
      );
    }

    expect(repository.savedFuels, isEmpty);
  });

  test('deletes the fuel', () async {
    await ManageCatalog(repository).deleteFuel('id-Etanol');

    expect(repository.deletedFuels, ['id-Etanol']);
  });

  group('products (RF21)', () {
    ProductDraft productDraft({
      String? id,
      String name = 'Boné',
      String price = '30',
      String points = '250',
    }) {
      return ProductDraft(
        id: id,
        name: name,
        price: Decimal.parse(price),
        pointsCost: Decimal.parse(points),
      );
    }

    test('saves a new product with its image', () async {
      await ManageCatalog(repository)
          .saveProduct(productDraft(name: ' Boné '), pickedImage);

      expect(repository.savedProducts.single.$1.name, 'Boné');
      expect(repository.savedProducts.single.$2, same(pickedImage));
    });

    test('keeps the image of a changed product', () async {
      await ManageCatalog(repository)
          .saveProduct(productDraft(id: 'id-Boné'), null);

      expect(repository.savedProducts.single.$2, isNull);
    });

    test('refuses a product without a name, without an image, with a price '
        'or a points cost that is not positive', () async {
      final manage = ManageCatalog(repository);

      for (final (draft, image, field) in [
        (productDraft(name: ''), pickedImage, ProductField.name),
        (productDraft(), null, ProductField.image),
        (productDraft(price: '0'), pickedImage, ProductField.price),
        (productDraft(price: '-30'), pickedImage, ProductField.price),
        (productDraft(points: '0'), pickedImage, ProductField.pointsCost),
        (productDraft(points: '-250'), pickedImage, ProductField.pointsCost),
      ]) {
        await expectLater(
          manage.saveProduct(draft, image),
          throwsA(
            isA<InvalidProductField>().having((e) => e.field, 'field', field),
          ),
        );
      }

      expect(repository.savedProducts, isEmpty);
    });

    test('deletes the product', () async {
      await ManageCatalog(repository).deleteProduct('id-Boné');

      expect(repository.deletedProducts, ['id-Boné']);
    });
  });

  group('types of discount (RF22)', () {
    DiscountTypeDraft discountDraft({
      String? fuelId = 'id-Gasolina comum',
      String amount = '20',
      String milestone = '200',
      int validityDays = 30,
    }) {
      return DiscountTypeDraft(
        fuelId: fuelId,
        amount: Decimal.parse(amount),
        milestoneLiters: Decimal.parse(milestone),
        validityDays: validityDays,
        nonCumulative: true,
      );
    }

    test('saves the type of discount', () async {
      repository = FakeCatalogRepository([fuel('Gasolina comum', '6.49')]);

      await ManageCatalog(repository).saveDiscountType(discountDraft());

      expect(repository.savedDiscountTypes.single.nonCumulative, isTrue);
    });

    test('refuses a type without the fuel, with an amount, milestone or '
        'validity that is not positive', () async {
      final manage = ManageCatalog(repository);

      for (final (draft, field) in [
        (discountDraft(fuelId: null), DiscountField.fuel),
        (discountDraft(amount: '0'), DiscountField.amount),
        (discountDraft(amount: '-20'), DiscountField.amount),
        (discountDraft(milestone: '0'), DiscountField.milestoneLiters),
        (discountDraft(milestone: '-200'), DiscountField.milestoneLiters),
        (discountDraft(validityDays: 0), DiscountField.validityDays),
        (discountDraft(validityDays: -30), DiscountField.validityDays),
      ]) {
        await expectLater(
          manage.saveDiscountType(draft),
          throwsA(
            isA<InvalidDiscountField>().having((e) => e.field, 'field', field),
          ),
        );
      }

      expect(repository.savedDiscountTypes, isEmpty);
    });

    test('deletes the type of discount', () async {
      await ManageCatalog(repository).deleteDiscountType('id-discount');

      expect(repository.deletedDiscountTypes, ['id-discount']);
    });
  });
}
