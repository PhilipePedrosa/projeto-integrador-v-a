import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/discount_form_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  final gasoline = fuel('Gasolina comum', '6.49');
  final ethanol = fuel('Etanol', '4.59');
  late FakeCatalogRepository repository;

  Future<DiscountFormCubit> cubit({
    bool editing = false,
    Exception? failure,
  }) async {
    repository = FakeCatalogRepository([ethanol, gasoline])..failure = failure;

    final form = DiscountFormCubit(
      manageCatalog: ManageCatalog(repository),
      getFuels: GetFuels(repository),
      discountType: editing
          ? discountType(gasoline, nonCumulative: true)
          : null,
    )..load();

    await pumpEventQueue();

    return form;
  }

  Future<DiscountFormCubit> save({
    String amount = '20',
    String? fuelId = 'id-Gasolina comum',
    String milestone = '200',
    String validity = '30',
    Exception? failure,
  }) async {
    final form = (await cubit(failure: failure))
      ..enterAmount(amount)
      ..enterMilestone(milestone)
      ..enterValidity(validity)
      ..setNonCumulative(nonCumulative: true);

    if (fuelId != null) {
      form.chooseFuel(fuelId);
    }

    await form.save();

    return form;
  }

  test('offers the fuels to choose', () async {
    final form = await cubit();

    expect(form.state.fuels.map((fuel) => fuel.name), [
      'Etanol',
      'Gasolina comum',
    ]);
  });

  test('starts with the data of the type being changed', () async {
    final form = await cubit(editing: true);

    expect(form.state.amount, '20,00');
    expect(form.state.milestone, '200,00');
    expect(form.state.validity, '30');
    expect(form.state.fuelId, 'id-Gasolina comum');
    expect(form.state.nonCumulative, isTrue);
    expect(form.state.editing, isTrue);
  });

  test('saves the type of discount (RF22)', () async {
    final form = await save();
    final draft = repository.savedDiscountTypes.single;

    expect(draft.fuelId, 'id-Gasolina comum');
    expect(draft.amount, Decimal.parse('20'));
    expect(draft.milestoneLiters, Decimal.parse('200'));
    expect(draft.validityDays, 30);
    expect(draft.nonCumulative, isTrue);
    expect(form.state.done, isTrue);
  });

  test('shows the error of each field', () async {
    expect(
      (await save(amount: '0')).state.amountError,
      'Informe um valor maior que zero, com até duas casas.',
    );
    expect(
      (await save(fuelId: null)).state.fuelError,
      'Escolha o combustível.',
    );
    expect(
      (await save(milestone: 'x')).state.milestoneError,
      'Informe a litragem do marco maior que zero, com até duas casas.',
    );
    expect(
      (await save(validity: '0')).state.validityError,
      'Informe a validade em dias, maior que zero.',
    );
    expect(
      (await save(validity: '3,5')).state.validityError,
      'Informe a validade em dias, maior que zero.',
    );
    expect(repository.savedDiscountTypes, isEmpty);
  });

  test('warns when the type could not be saved', () async {
    final form = await save(failure: Exception('offline'));

    expect(form.state.errorMessage, 'Não foi possível salvar. Tente de novo.');
  });

  test('deletes the type being changed', () async {
    final form = await cubit(editing: true);

    await form.delete();

    expect(repository.deletedDiscountTypes, ['id-Gasolina comum-200']);
    expect(form.state.done, isTrue);
  });

  test('warns when the type could not be deleted', () async {
    final form = await cubit(editing: true, failure: Exception('offline'));

    await form.delete();

    expect(form.state.errorMessage, 'Não foi possível excluir. Tente de novo.');

    await form.close();
  });
}
