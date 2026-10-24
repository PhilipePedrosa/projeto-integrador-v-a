import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/sign_in_messages.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInCubit extends Cubit<SignInState> {
  SignInCubit({
    required this._signIn,
    required this._checkStationNetwork,
    this._now = DateTime.now,
  }) : super(const SignInState());

  final SignIn _signIn;
  final CheckStationNetwork _checkStationNetwork;
  final DateTime Function() _now;

  void enterIdentifier(String identifier) {
    emit(state.copyWith(identifier: identifier));
  }

  void enterPassword(String password) {
    emit(state.copyWith(password: password));
  }

  Future<void> checkStationNetwork() async {
    final available = await _checkStationNetwork.execute();

    emit(state.copyWith(operatorAccess: available));
  }

  void chooseAccess(AccessMode mode) => emit(state.copyWith(accessMode: mode));

  Future<void> signIn() async {
    final document = Cpf(state.identifier);
    final password = _password();

    if (!document.isValid() || password == null) {
      emit(
        state.copyWith(
          identifierError: document.isValid()
              ? null
              : 'Informe um CPF ou CNPJ válido.',
          passwordError: password == null ? invalidPassword : null,
        ),
      );

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final session = await _signIn.execute(document, password);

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
      InvalidCredentials() => 'CPF ou CNPJ ou senha incorretos.',
      SignInLocked(:final until) => lockMessage(until, _now()),
      _ => signInFailed,
    };
  }
}
