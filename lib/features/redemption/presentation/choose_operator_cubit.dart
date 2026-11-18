import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/redemption/domain/choose_redemption_operator.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/presentation/choose_operator_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/choose_operator_state.dart';

class ChooseOperatorCubit extends Cubit<ChooseOperatorState> {
  ChooseOperatorCubit({
    required this._chooseRedemptionOperator,
    required this._currentUserId,
  }) : super(const ChooseOperatorState());

  static const _passwordLength = 6;
  static const wrongPassword = 'Senha incorreta.';
  static const refused = 'Este operador não pode fazer resgates agora.';
  static const offline =
      'Não foi possível falar com o servidor. Tente de novo.';

  final ChooseRedemptionOperator _chooseRedemptionOperator;
  final String _currentUserId;

  Future<void> load() async {
    final operators = await _chooseRedemptionOperator.operators();

    emit(
      ChooseOperatorState(
        operators: operators,
        current: operators
            .where((operator) => operator.id == _currentUserId)
            .firstOrNull,
      ),
    );
  }

  void useCurrent() => emit(state.copyWith(chosen: state.current));

  void select(RedemptionOperator operator) {
    emit(state.copyWith(selected: operator, password: ''));
  }

  Future<void> enterPassword(String password) async {
    emit(state.copyWith(password: password));

    if (password.length < _passwordLength) {
      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final chosen = await _chooseRedemptionOperator.confirm(
        state.selected!,
        password,
      );

      emit(state.copyWith(isBusy: false, chosen: chosen));
    } on Exception catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          password: '',
          errorMessage: _message(error),
        ),
      );
    }
  }

  static String _message(Exception error) {
    return switch (error) {
      WrongOperatorPassword() => wrongPassword,
      OperatorLocked(:final until) =>
        'Muitas tentativas erradas. Tente de novo às '
            '${formatTime(until.toLocal())}.',
      OperatorRefused() => refused,
      _ => offline,
    };
  }
}
