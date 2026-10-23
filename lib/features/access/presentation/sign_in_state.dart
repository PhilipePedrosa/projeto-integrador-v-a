import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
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
    this.networkProof,
    this.accessMode = AccessMode.customer,
  });

  final String identifier;
  final String password;
  final String? identifierError;
  final String? passwordError;
  final String? errorMessage;
  final bool isBusy;
  final Session? session;
  final NetworkProof? networkProof;
  final AccessMode accessMode;

  SignInState copyWith({
    String? identifier,
    String? password,
    String? identifierError,
    String? passwordError,
    String? errorMessage,
    bool? isBusy,
    Session? session,
    NetworkProof? networkProof,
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
      networkProof: networkProof ?? this.networkProof,
      accessMode: accessMode ?? this.accessMode,
    );
  }
}
