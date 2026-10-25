import 'package:flutter/foundation.dart';

@immutable
class AdminRegistrationState {
  const AdminRegistrationState({
    this.username = '',
    this.name = '',
    this.cpf = '',
    this.usernameError,
    this.nameError,
    this.cpfError,
    this.errorMessage,
    this.isBusy = false,
    this.temporaryPassword,
  });

  final String username;
  final String name;
  final String cpf;
  final String? usernameError;
  final String? nameError;
  final String? cpfError;
  final String? errorMessage;
  final bool isBusy;
  final String? temporaryPassword;

  AdminRegistrationState copyWith({
    String? username,
    String? name,
    String? cpf,
    String? usernameError,
    String? nameError,
    String? cpfError,
    String? errorMessage,
    bool? isBusy,
    String? temporaryPassword,
  }) {
    return AdminRegistrationState(
      username: username ?? this.username,
      name: name ?? this.name,
      cpf: cpf ?? this.cpf,
      usernameError: usernameError,
      nameError: nameError,
      cpfError: cpfError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      temporaryPassword: temporaryPassword ?? this.temporaryPassword,
    );
  }
}
