import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/presentation/operator_detail_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorDetailCubit extends Cubit<OperatorDetailState> {
  OperatorDetailCubit({
    required this._manageOperators,
    required Operator operator,
  }) : super(OperatorDetailState(operator: operator));

  static const ownAccess = 'Você não pode alterar o próprio acesso.';
  static const changeFailed = 'Não foi possível salvar. Tente de novo.';

  final ManageOperators _manageOperators;

  void show(Operator operator) => emit(OperatorDetailState(operator: operator));

  Future<void> setActive({required bool active}) async {
    final operator = state.operator;

    emit(OperatorDetailState(operator: operator, isBusy: true));

    try {
      emit(
        OperatorDetailState(
          operator: await _manageOperators.setActive(operator, active: active),
        ),
      );
    } on OwnAccessUnchangeable {
      emit(OperatorDetailState(operator: operator, errorMessage: ownAccess));
    } on Exception {
      emit(OperatorDetailState(operator: operator, errorMessage: changeFailed));
    }
  }

  Future<void> resetPassword() async {
    final operator = state.operator;

    emit(OperatorDetailState(operator: operator, isBusy: true));

    try {
      emit(
        OperatorDetailState(
          operator: operator,
          temporaryPassword: await _manageOperators.resetPassword(operator),
        ),
      );
    } on OwnAccessUnchangeable {
      emit(OperatorDetailState(operator: operator, errorMessage: ownAccess));
    } on Exception {
      emit(OperatorDetailState(operator: operator, errorMessage: changeFailed));
    }
  }
}
