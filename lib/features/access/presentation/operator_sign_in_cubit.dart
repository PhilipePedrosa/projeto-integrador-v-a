import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_state.dart';
import 'package:conecta/features/access/presentation/sign_in_messages.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorSignInCubit extends Cubit<OperatorSignInState> {
  OperatorSignInCubit({required this._signIn, this._now = DateTime.now})
    : super(const OperatorSignInState());

  final SignIn _signIn;
  final DateTime Function() _now;

  void enterUsername(String username) {
    emit(state.copyWith(username: username));
  }

  void enterPassword(String password) {
    emit(state.copyWith(password: password));
  }

  Future<void> signIn() async {
    final username = state.username.trim();
    final password = _password();

    if (username.isEmpty || password == null) {
      emit(
        state.copyWith(
          usernameError: username.isEmpty ? 'Informe o nome de usuário.' : null,
          passwordError: password == null ? invalidPassword : null,
        ),
      );

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final session = await _signIn.executeAsOperator(username, password);

      emit(state.copyWith(isBusy: false, session: session));
    } on Exception catch (exception) {
      emit(state.copyWith(isBusy: false, errorMessage: _message(exception)));
    }
  }

  Password? _password() {
    try {
      return Password.create(state.password);
    } on FormatException {
      return null;
    }
  }

  String _message(Exception exception) {
    return switch (exception) {
      InvalidCredentials() => 'Usuário ou senha incorretos.',
      OutsideStationNetwork() => 'O login precisa ser feito na rede do posto.',
      SignInLocked(:final until) => lockMessage(until, _now()),
      _ => signInFailed,
    };
  }
}
