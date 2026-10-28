import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  test('follows the fuels of the catalog (RF23)', () async {
    final repository = FakeCatalogRepository([fuel('Etanol', '4.59')]);

    final fuels = await GetFuels(repository).execute().first;

    expect(fuels.single.name, 'Etanol');
  });
}
