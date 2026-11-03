import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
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
    this.biometricKind,
    this.login,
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
  final BiometricKind? biometricKind;
  final StoredLogin? login;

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
    ValueGetter<BiometricKind?>? biometricKind,
    StoredLogin? login,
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
      biometricKind: biometricKind == null
          ? this.biometricKind
          : biometricKind(),
      login: login ?? this.login,
    );
  }
}
