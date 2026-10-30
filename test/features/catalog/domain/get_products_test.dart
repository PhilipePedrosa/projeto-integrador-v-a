import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  test('follows the products of the store (RF21)', () async {
    final repository = FakeCatalogRepository([], [product('Boné', '250')]);

    final products = await GetProducts(repository).execute().first;

    expect(products.single.name, 'Boné');
  });
}
