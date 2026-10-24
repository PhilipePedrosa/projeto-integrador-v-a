import 'package:conecta/core/domain/session.dart';
import 'package:flutter/foundation.dart';

@immutable
class OperatorSignInState {
  const OperatorSignInState({
    this.username = '',
    this.password = '',
    this.usernameError,
    this.passwordError,
    this.errorMessage,
    this.isBusy = false,
    this.session,
  });

  final String username;
  final String password;
  final String? usernameError;
  final String? passwordError;
  final String? errorMessage;
  final bool isBusy;
  final Session? session;

  OperatorSignInState copyWith({
    String? username,
    String? password,
    String? usernameError,
    String? passwordError,
    String? errorMessage,
    bool? isBusy,
    Session? session,
  }) {
    return OperatorSignInState(
      username: username ?? this.username,
      password: password ?? this.password,
      usernameError: usernameError,
      passwordError: passwordError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      session: session ?? this.session,
    );
  }
}
