import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_fields.dart';
import 'package:flutter/foundation.dart';

enum SignUpStep { document, personalData, contact, address, password }

@immutable
class SignUpState {
  const SignUpState({
    this.step = SignUpStep.document,
    this.fields = const SignUpFields(),
    this.termsAccepted = false,
    this.marketingConsent = false,
    this.isBusy = false,
    this.errorMessage,
    this.session,
  });

  final SignUpStep step;
  final SignUpFields fields;
  final bool termsAccepted;
  final bool marketingConsent;
  final bool isBusy;
  final String? errorMessage;
  final Session? session;

  double get progress => (step.index + 1) / SignUpStep.values.length;

  bool get isLastStep => step == SignUpStep.values.last;

  SignUpState copyWith({
    SignUpStep? step,
    SignUpFields? fields,
    bool? termsAccepted,
    bool? marketingConsent,
    bool? isBusy,
    String? errorMessage,
    Session? session,
  }) {
    return SignUpState(
      step: step ?? this.step,
      fields: fields ?? this.fields,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      marketingConsent: marketingConsent ?? this.marketingConsent,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage,
      session: session ?? this.session,
    );
  }
}
