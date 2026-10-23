import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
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
    final proof = await _checkStationNetwork.execute();

    emit(state.copyWith(networkProof: proof));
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
          passwordError: password == null
              ? 'A senha deve ter 6 números.'
              : null,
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
      SignInLocked(:final until) =>
        'Login bloqueado por 15 minutos após 5 tentativas erradas. '
            'Tente de novo em ${_minutesUntil(until)} min.',
      _ => 'Não foi possível entrar. Tente de novo.',
    };
  }

  int _minutesUntil(DateTime end) {
    final seconds = end.difference(_now()).inSeconds;

    return seconds <= 0 ? 1 : (seconds / Duration.secondsPerMinute).ceil();
  }
}
