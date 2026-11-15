import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/presentation/operator_edit_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorEditCubit extends Cubit<OperatorEditState> {
  OperatorEditCubit({required this._manageOperators, required this._operator})
    : super(OperatorEditState(name: _operator.name, role: _operator.role));

  static const missingName = 'Informe o nome.';
  static const ownAccess = 'Você não pode alterar o próprio acesso.';
  static const saveFailed = 'Não foi possível salvar. Tente de novo.';

  final ManageOperators _manageOperators;
  final Operator _operator;

  void enterName(String name) => emit(state.copyWith(name: name));

  void chooseRole(Role role) => emit(state.copyWith(role: role));

  Future<void> save() async {
    if (state.name.trim().isEmpty) {
      emit(state.copyWith(nameError: missingName));

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final saved = await _manageOperators.update(
        _operator,
        name: state.name,
        role: state.role,
      );

      emit(state.copyWith(isBusy: false, saved: saved));
    } on OwnAccessUnchangeable {
      emit(state.copyWith(isBusy: false, errorMessage: ownAccess));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: saveFailed));
    }
  }
}
