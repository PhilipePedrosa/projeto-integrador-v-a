import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  late FakeCatalogRepository repository;

  FuelFormCubit cubit({bool editing = false, Exception? failure}) {
    repository = FakeCatalogRepository()..failure = failure;

    return FuelFormCubit(
      manageCatalog: ManageCatalog(repository),
      fuel: editing ? fuel('Etanol', '4.59', points: '1.50') : null,
    );
  }

  Future<FuelFormCubit> save({
    String name = 'Gasolina comum',
    String price = '6,49',
    String points = '1,5',
    Exception? failure,
  }) async {
    final form = cubit(failure: failure)
      ..enterName(name)
      ..enterPrice(price)
      ..enterPoints(points);

    await form.save();

    return form;
  }

  test('starts with the data of the fuel being changed', () {
    final form = cubit(editing: true);

    expect(form.state.name, 'Etanol');
    expect(form.state.price, '4,59');
    expect(form.state.points, '1,50');
    expect(form.state.editing, isTrue);
  });

  test('saves the fuel with the numbers typed with the comma (RF24)', () async {
    final form = await save();

    expect(repository.savedFuels.single.name, 'Gasolina comum');
    expect(repository.savedFuels.single.pricePerLiter, Decimal.parse('6.49'));
    expect(repository.savedFuels.single.pointsPerLiter, Decimal.parse('1.5'));
    expect(form.state.done, isTrue);
  });

  test('keeps the identifier of the fuel being changed', () async {
    final form = cubit(editing: true)..enterPoints('2');

    await form.save();

    expect(repository.savedFuels.single.id, 'id-Etanol');
    expect(repository.savedFuels.single.pointsPerLiter, Decimal.parse('2'));
  });

  test('shows the error of each field', () async {
    expect(
      (await save(name: ' ')).state.nameError,
      'Informe o nome do combustível.',
    );
    expect(
      (await save(price: '0')).state.priceError,
      'Informe um preço maior que zero, com até duas casas.',
    );
    expect(
      (await save(price: '6,499')).state.priceError,
      'Informe um preço maior que zero, com até duas casas.',
    );
    expect(
      (await save(points: 'muitos')).state.pointsError,
      'Informe os pontos por litro, com até duas casas.',
    );
    expect(repository.savedFuels, isEmpty);
  });

  test('points to the name used by another fuel', () async {
    final form = await save(failure: const DuplicatedFuelName());

    expect(form.state.nameError, 'Já existe um combustível com esse nome.');
    expect(form.state.done, isFalse);
  });

  test('warns when the fuel could not be saved', () async {
    final form = await save(failure: Exception('offline'));

    expect(form.state.errorMessage, 'Não foi possível salvar. Tente de novo.');
    expect(form.state.isBusy, isFalse);
  });

  test('deletes the fuel being changed', () async {
    final form = cubit(editing: true);

    await form.delete();

    expect(repository.deletedFuels, ['id-Etanol']);
    expect(form.state.done, isTrue);
  });

  test('warns when the fuel could not be deleted', () async {
    final form = FuelFormCubit(
      manageCatalog: ManageCatalog(
        FakeCatalogRepository()..failure = Exception('offline'),
      ),
      fuel: fuel('Etanol', '4.59'),
    );

    await form.delete();

    expect(form.state.errorMessage, 'Não foi possível excluir. Tente de novo.');
    expect(form.state.done, isFalse);
  });
}
