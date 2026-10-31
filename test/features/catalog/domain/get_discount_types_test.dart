import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  test('follows the types of discount (RF22)', () async {
    final gasoline = fuel('Gasolina comum', '6.49');
    final repository = FakeCatalogRepository(
      [gasoline],
      [],
      [discountType(gasoline)],
    );

    final types = await GetDiscountTypes(repository).execute().first;

    expect(types.single.fuel.name, 'Gasolina comum');
  });
}
