import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/presentation/discount_types_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  test('starts loading and then shows the types of discount', () async {
    final gasoline = fuel('Gasolina comum', '6.49');
    final cubit = DiscountTypesCubit(
      getDiscountTypes: GetDiscountTypes(
        FakeCatalogRepository([gasoline], [], [discountType(gasoline)]),
      ),
    );

    expect(cubit.state.discountTypes, isNull);

    cubit.load();
    await pumpEventQueue();

    expect(cubit.state.discountTypes?.single.fuel.name, 'Gasolina comum');

    await cubit.close();
  });
}
