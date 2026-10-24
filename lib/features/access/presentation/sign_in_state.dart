import 'package:conecta/core/domain/session.dart';
import 'package:flutter/foundation.dart';

enum AccessMode { customer, operator }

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
    this.operatorAccess = false,
    this.accessMode = AccessMode.customer,
  });

  final String identifier;
  final String password;
  final String? identifierError;
  final String? passwordError;
  final String? errorMessage;
  final bool isBusy;
  final Session? session;
  final bool operatorAccess;
  final AccessMode accessMode;

  SignInState copyWith({
    String? identifier,
    String? password,
    String? identifierError,
    String? passwordError,
    String? errorMessage,
    bool? isBusy,
    Session? session,
    bool? operatorAccess,
    AccessMode? accessMode,
  }) {
    return SignInState(
      identifier: identifier ?? this.identifier,
      password: password ?? this.password,
      identifierError: identifierError,
      passwordError: passwordError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      session: session ?? this.session,
      operatorAccess: operatorAccess ?? this.operatorAccess,
      accessMode: accessMode ?? this.accessMode,
    );
  }
}
