import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/products_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  test('starts loading and then shows the products to manage', () async {
    final cubit = ProductsCubit(
      getProducts: GetProducts(
        FakeCatalogRepository([], [product('Boné', '250')]),
      ),
    );

    expect(cubit.state, isNull);

    cubit.load();
    await pumpEventQueue();

    expect(cubit.state?.single.name, 'Boné');

    await cubit.close();
  });
}
