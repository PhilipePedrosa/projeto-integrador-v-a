import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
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
    this.login,
  });

  final String username;
  final String password;
  final String? passwordError;
  final String? errorMessage;
  final bool isBusy;
  final Session? session;
  final StoredLogin? login;

  OperatorSignInState copyWith({
    String? username,
    String? password,
    String? passwordError,
    String? errorMessage,
    bool? isBusy,
    Session? session,
    StoredLogin? login,
  }) {
    return OperatorSignInState(
      username: username ?? this.username,
      password: password ?? this.password,
      passwordError: passwordError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      session: session ?? this.session,
      login: login ?? this.login,
    );
  }
}
