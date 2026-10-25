import 'package:conecta/core/domain/session.dart';
import 'package:flutter/foundation.dart';

@immutable
class OperatorSignInState {
  const OperatorSignInState({
    this.username = '',
    this.password = '',
    this.passwordError,
    this.errorMessage,
    this.isBusy = false,
    this.session,
  });

  final String username;
  final String password;
  final String? passwordError;
  final String? errorMessage;
  final bool isBusy;
  final Session? session;

  OperatorSignInState copyWith({
    String? username,
    String? password,
    String? passwordError,
    String? errorMessage,
    bool? isBusy,
    Session? session,
  }) {
    return OperatorSignInState(
      username: username ?? this.username,
      password: password ?? this.password,
      passwordError: passwordError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      session: session ?? this.session,
    );
  }
}
