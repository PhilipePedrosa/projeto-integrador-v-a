import 'package:conecta/core/domain/session.dart';
import 'package:flutter/foundation.dart';

@immutable
class SignInState {
  const SignInState({
    this.identifier = '',
    this.password = '',
    this.identifierError,
    this.passwordError,
    this.errorMessage,
    this.isBusy = false,
    this.session,
  });

  final String identifier;
  final String password;
  final String? identifierError;
  final String? passwordError;
  final String? errorMessage;
  final bool isBusy;
  final Session? session;

  SignInState copyWith({
    String? identifier,
    String? password,
    String? identifierError,
    String? passwordError,
    String? errorMessage,
    bool? isBusy,
    Session? session,
  }) {
    return SignInState(
      identifier: identifier ?? this.identifier,
      password: password ?? this.password,
      identifierError: identifierError,
      passwordError: passwordError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      session: session ?? this.session,
    );
  }
}
