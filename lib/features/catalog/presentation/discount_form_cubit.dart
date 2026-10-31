import 'dart:async';

import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/discount_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DiscountFormCubit extends Cubit<DiscountFormState> {
  DiscountFormCubit({
    required this._manageCatalog,
    required this._getFuels,
    DiscountType? discountType,
  }) : _id = discountType?.id,
       super(
         discountType == null
             ? const DiscountFormState(editing: false)
             : DiscountFormState(
                 editing: true,
                 amount: formatDecimal(discountType.amount),
                 fuelId: discountType.fuel.id,
                 milestone: formatDecimal(discountType.milestoneLiters),
                 validity: '${discountType.validityDays}',
                 nonCumulative: discountType.nonCumulative,
               ),
       );

  static const invalidAmount =
      'Informe um valor maior que zero, com até duas casas.';
  static const missingFuel = 'Escolha o combustível.';
  static const invalidMilestone =
      'Informe a litragem do marco maior que zero, com até duas casas.';
  static const invalidValidity = 'Informe a validade em dias, maior que zero.';
  static const saveFailed = 'Não foi possível salvar. Tente de novo.';
  static const deleteFailed = 'Não foi possível excluir. Tente de novo.';
  static final _days = RegExp(r'^\d{1,4}$');

  final ManageCatalog _manageCatalog;
  final GetFuels _getFuels;
  final String? _id;
  StreamSubscription<List<Fuel>>? _subscription;

  void load() {
    _subscription = _getFuels.execute().listen(
      (fuels) => emit(state.copyWith(fuels: fuels)),
    );
  }

  void enterAmount(String amount) => emit(state.copyWith(amount: amount));

  void chooseFuel(String fuelId) => emit(state.copyWith(fuelId: fuelId));

  void enterMilestone(String milestone) {
    emit(state.copyWith(milestone: milestone));
  }

  void enterValidity(String validity) {
    emit(state.copyWith(validity: validity));
  }

  void setNonCumulative({required bool nonCumulative}) {
    emit(state.copyWith(nonCumulative: nonCumulative));
  }

  Future<void> save() async {
    final amount = parseDecimal(state.amount);
    final milestone = parseDecimal(state.milestone);
    final validity = _days.hasMatch(state.validity.trim())
        ? int.parse(state.validity.trim())
        : null;

    if (amount == null || milestone == null || validity == null) {
      emit(
        state.copyWith(
          amountError: amount == null ? invalidAmount : null,
          milestoneError: milestone == null ? invalidMilestone : null,
          validityError: validity == null ? invalidValidity : null,
        ),
      );

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      await _manageCatalog.saveDiscountType(
        DiscountTypeDraft(
          id: _id,
          fuelId: state.fuelId,
          amount: amount,
          milestoneLiters: milestone,
          validityDays: validity,
          nonCumulative: state.nonCumulative,
        ),
      );
      emit(state.copyWith(isBusy: false, done: true));
    } on InvalidDiscountField catch (invalid) {
      emit(_fieldError(invalid.field));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: saveFailed));
    }
  }

  Future<void> delete() async {
    emit(state.copyWith(isBusy: true));

    try {
      await _manageCatalog.deleteDiscountType(_id!);
      emit(state.copyWith(isBusy: false, done: true));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: deleteFailed));
    }
  }

  DiscountFormState _fieldError(DiscountField field) {
    return switch (field) {
      DiscountField.fuel => state.copyWith(
        isBusy: false,
        fuelError: missingFuel,
      ),
      DiscountField.amount => state.copyWith(
        isBusy: false,
        amountError: invalidAmount,
      ),
      DiscountField.milestoneLiters => state.copyWith(
        isBusy: false,
        milestoneError: invalidMilestone,
      ),
      DiscountField.validityDays => state.copyWith(
        isBusy: false,
        validityError: invalidValidity,
      ),
    };
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();

    return super.close();
  }
}
