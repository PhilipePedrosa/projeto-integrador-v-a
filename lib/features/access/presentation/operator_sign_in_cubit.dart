import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_state.dart';
import 'package:conecta/features/access/presentation/sign_in_messages.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorSignInCubit extends Cubit<OperatorSignInState> {
  OperatorSignInCubit({required this._signIn, this._now = DateTime.now})
    : super(const OperatorSignInState());

  static const invalidSystemPassword =
      'Com o usuário em branco, a senha tem 12 números.';
  static final _systemPassword = RegExp(r'^\d{12}$');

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
    final system = username.isEmpty;

    if (system
        ? !_systemPassword.hasMatch(state.password)
        : _password() == null) {
      emit(
        state.copyWith(
          passwordError: system ? invalidSystemPassword : invalidPassword,
        ),
      );

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final session = system
          ? await _signIn.executeAsSystem(state.password)
          : await _signIn.executeOnStation(username, _password()!);
      final keepsLogin = !system && !session.temporaryPassword;

      emit(
        state.copyWith(
          isBusy: false,
          session: session,
          login: keepsLogin
              ? StoredLogin(identifier: username, password: state.password)
              : null,
        ),
      );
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
      OutsideStationNetwork() => outsideStationNetwork,
      SignInLocked(:final until) => lockMessage(until, _now()),
      _ => signInFailed,
    };
  }
}
