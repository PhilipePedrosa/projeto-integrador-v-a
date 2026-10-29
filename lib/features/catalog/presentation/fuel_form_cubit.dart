import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FuelFormCubit extends Cubit<FuelFormState> {
  FuelFormCubit({required this._manageCatalog, Fuel? fuel})
    : _id = fuel?.id,
      super(
        FuelFormState(
          editing: fuel != null,
          name: fuel?.name ?? '',
          price: fuel == null ? '' : formatDecimal(fuel.pricePerLiter),
          points: fuel == null ? '' : formatDecimal(fuel.pointsPerLiter),
        ),
      );

  static const missingName = 'Informe o nome do combustível.';
  static const invalidPrice =
      'Informe um preço maior que zero, com até duas casas.';
  static const invalidPoints =
      'Informe os pontos por litro, com até duas casas.';
  static const duplicatedName = 'Já existe um combustível com esse nome.';
  static const saveFailed = 'Não foi possível salvar. Tente de novo.';
  static const deleteFailed = 'Não foi possível excluir. Tente de novo.';

  final ManageCatalog _manageCatalog;
  final String? _id;

  void enterName(String name) => emit(state.copyWith(name: name));

  void enterPrice(String price) => emit(state.copyWith(price: price));

  void enterPoints(String points) => emit(state.copyWith(points: points));

  Future<void> save() async {
    final price = parseDecimal(state.price);
    final points = parseDecimal(state.points);

    if (price == null || points == null) {
      emit(
        state.copyWith(
          priceError: price == null ? invalidPrice : null,
          pointsError: points == null ? invalidPoints : null,
        ),
      );

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      await _manageCatalog.saveFuel(
        FuelDraft(
          id: _id,
          name: state.name,
          pricePerLiter: price,
          pointsPerLiter: points,
        ),
      );
      emit(state.copyWith(isBusy: false, done: true));
    } on Exception catch (exception) {
      emit(_failure(exception));
    }
  }

  Future<void> delete() async {
    emit(state.copyWith(isBusy: true));

    try {
      await _manageCatalog.deleteFuel(_id!);
      emit(state.copyWith(isBusy: false, done: true));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: deleteFailed));
    }
  }

  FuelFormState _failure(Exception exception) {
    return switch (exception) {
      InvalidFuelField(field: FuelField.name) => state.copyWith(
        isBusy: false,
        nameError: missingName,
      ),
      InvalidFuelField(field: FuelField.pricePerLiter) => state.copyWith(
        isBusy: false,
        priceError: invalidPrice,
      ),
      InvalidFuelField(field: FuelField.pointsPerLiter) => state.copyWith(
        isBusy: false,
        pointsError: invalidPoints,
      ),
      DuplicatedFuelName() => state.copyWith(
        isBusy: false,
        nameError: duplicatedName,
      ),
      _ => state.copyWith(isBusy: false, errorMessage: saveFailed),
    };
  }
}
