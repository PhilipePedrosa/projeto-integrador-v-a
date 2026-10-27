import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/presentation/totem_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  test('starts loading', () {
    final cubit = TotemCubit(getFuels: GetFuels(FakeCatalogRepository()));

    expect(cubit.state.fuels, isNull);
  });

  test(
    'shows the fuels and the time of the latest price update (RF23)',
    () async {
      final repository = FakeCatalogRepository();
      final cubit = TotemCubit(getFuels: GetFuels(repository))..load();

      await pumpEventQueue();
      repository.publish([
        fuel('Etanol', '4.59', updatedAt: DateTime(2026, 10, 27, 9, 10)),
        fuel(
          'Gasolina comum',
          '6.49',
          updatedAt: DateTime(2026, 10, 27, 14, 32),
        ),
      ]);
      await pumpEventQueue();

      expect(cubit.state.fuels?.map((fuel) => fuel.name), [
        'Etanol',
        'Gasolina comum',
      ]);
      expect(cubit.state.lastUpdate, DateTime(2026, 10, 27, 14, 32));

      await cubit.close();
    },
  );

  test('has no update time without fuels', () async {
    final cubit = TotemCubit(getFuels: GetFuels(FakeCatalogRepository()))
      ..load();

    await pumpEventQueue();

    expect(cubit.state.fuels, isEmpty);
    expect(cubit.state.lastUpdate, isNull);

    await cubit.close();
  });
}
