import 'package:conecta/core/domain/role.dart';
import 'package:flutter/foundation.dart';

@immutable
class OperatorRegistrationState {
  const OperatorRegistrationState({
    required this.role,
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

  final Role role;
  final String username;
  final String name;
  final String cpf;
  final String? usernameError;
  final String? nameError;
  final String? cpfError;
  final String? errorMessage;
  final bool isBusy;
  final String? temporaryPassword;

  OperatorRegistrationState copyWith({
    Role? role,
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
    return OperatorRegistrationState(
      role: role ?? this.role,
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
