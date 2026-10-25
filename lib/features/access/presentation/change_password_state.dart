import 'package:conecta/core/domain/session.dart';
import 'package:flutter/foundation.dart';

@immutable
class ChangePasswordState {
  const ChangePasswordState({
    this.newPassword = '',
    this.confirmation = '',
    this.newPasswordError,
    this.confirmationError,
    this.errorMessage,
    this.isBusy = false,
    this.session,
  });

  final String newPassword;
  final String confirmation;
  final String? newPasswordError;
  final String? confirmationError;
  final String? errorMessage;
  final bool isBusy;
  final Session? session;

  ChangePasswordState copyWith({
    String? newPassword,
    String? confirmation,
    String? newPasswordError,
    String? confirmationError,
    String? errorMessage,
    bool? isBusy,
    Session? session,
  }) {
    return ChangePasswordState(
      newPassword: newPassword ?? this.newPassword,
      confirmation: confirmation ?? this.confirmation,
      newPasswordError: newPasswordError,
      confirmationError: confirmationError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      session: session ?? this.session,
    );
  }
}
