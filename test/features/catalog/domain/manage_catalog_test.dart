import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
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

  test('refuses a fuel without a name, with a price that is not positive or '
      'with negative points', () async {
    final manage = ManageCatalog(repository);

    for (final (invalid, field) in [
      (draft(name: ' '), FuelField.name),
      (draft(price: '0'), FuelField.pricePerLiter),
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
}
