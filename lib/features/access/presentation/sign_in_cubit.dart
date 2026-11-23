import 'package:conecta/core/domain/parse_document.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/enter_hot_petro_mode.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/sign_in_with_biometrics.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/sign_in_messages.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInCubit extends Cubit<SignInState> {
  SignInCubit({
    required this._signIn,
    required this._enterHotPetroMode,
    required this._checkStationNetwork,
    required this._signInWithBiometrics,
    this._now = DateTime.now,
  }) : super(const SignInState());

  static const hotPetroOutside =
      'O Modo Hot Petro só funciona na rede do posto.';

  final SignIn _signIn;
  final EnterHotPetroMode _enterHotPetroMode;
  final CheckStationNetwork _checkStationNetwork;
  final SignInWithBiometrics _signInWithBiometrics;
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

  Future<void> checkBiometrics() async {
    final kind = await _signInWithBiometrics.availableKind();

    emit(state.copyWith(biometricKind: () => kind));
  }

  void chooseAccess(AccessMode mode) => emit(state.copyWith(accessMode: mode));

  Future<void> signIn() async {
    final document = parseDocument(state.identifier);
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

      emit(
        state.copyWith(
          isBusy: false,
          session: session,
          login: session.temporaryPassword
              ? null
              : StoredLogin(
                  identifier: document.value,
                  password: password.value,
                ),
        ),
      );
    } on Exception catch (exception) {
      emit(state.copyWith(isBusy: false, errorMessage: _message(exception)));
    }
  }

  Future<void> signInWithBiometrics() async {
    emit(state.copyWith(isBusy: true));

    try {
      final session = await _signInWithBiometrics.execute();

      emit(state.copyWith(isBusy: false, session: session));
    } on InvalidCredentials {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: biometricPasswordChanged,
          biometricKind: () => null,
        ),
      );
    } on Exception catch (exception) {
      emit(state.copyWith(isBusy: false, errorMessage: _message(exception)));
    }
  }

  Future<void> enterHotPetroMode() async {
    emit(state.copyWith(isBusy: true));

    try {
      final session = await _enterHotPetroMode.execute();

      emit(state.copyWith(isBusy: false, session: session));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: hotPetroOutside));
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
      OutsideStationNetwork() => outsideStationNetwork,
      SignInLocked(:final until) => lockMessage(until, _now()),
      _ => signInFailed,
    };
  }
}
