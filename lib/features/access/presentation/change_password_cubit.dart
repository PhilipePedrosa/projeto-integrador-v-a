import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/access/domain/change_temporary_password.dart';
import 'package:conecta/features/access/presentation/change_password_state.dart';
import 'package:conecta/features/access/presentation/sign_in_messages.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit({required this._changePassword})
    : super(const ChangePasswordState());

  static const repeatedTemporaryPassword = 'A nova senha não pode ser 123123.';
  static const passwordMismatch = 'As senhas não conferem.';
  static const changeFailed = 'Não foi possível trocar a senha. Tente de novo.';

  final ChangeTemporaryPassword _changePassword;

  void enterNewPassword(String password) {
    emit(state.copyWith(newPassword: password));
  }

  void enterConfirmation(String confirmation) {
    emit(state.copyWith(confirmation: confirmation));
  }

  Future<void> save() async {
    final Password password;

    try {
      password = Password.create(state.newPassword);
    } on FormatException {
      emit(state.copyWith(newPasswordError: invalidPassword));

      return;
    }

    if (state.confirmation != state.newPassword) {
      emit(state.copyWith(confirmationError: passwordMismatch));

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final session = await _changePassword.execute(password);

      emit(state.copyWith(isBusy: false, session: session));
    } on RepeatedTemporaryPassword {
      emit(
        state.copyWith(
          isBusy: false,
          newPasswordError: repeatedTemporaryPassword,
        ),
      );
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: changeFailed));
    }
  }
}
