import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  test('starts loading and then shows the products of the store', () async {
    final cubit = StoreCubit(
      getProducts: GetProducts(
        FakeCatalogRepository([], [product('Boné', '250')]),
      ),
    );

    expect(cubit.state.products, isNull);

    cubit.load();
    await pumpEventQueue();

    expect(cubit.state.products?.single.name, 'Boné');

    await cubit.close();
  });
}
