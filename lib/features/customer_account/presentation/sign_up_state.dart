import 'package:conecta/core/domain/person_type.dart';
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
    this.companyLookupFailed = false,
    this.errorMessage,
    this.session,
  });

  final SignUpStep step;
  final SignUpFields fields;
  final bool termsAccepted;
  final bool marketingConsent;
  final bool isBusy;
  final bool companyLookupFailed;
  final String? errorMessage;
  final Session? session;

  List<SignUpStep> get steps {
    return fields.personType == PersonType.company
        ? SignUpStep.values
              .where((step) => step != SignUpStep.personalData)
              .toList()
        : SignUpStep.values;
  }

  int get stepNumber => steps.indexOf(step) + 1;

  double get progress => stepNumber / steps.length;

  bool get isLastStep => step == steps.last;

  SignUpState copyWith({
    SignUpStep? step,
    SignUpFields? fields,
    bool? termsAccepted,
    bool? marketingConsent,
    bool? isBusy,
    bool? companyLookupFailed,
    String? errorMessage,
    Session? session,
  }) {
    return SignUpState(
      step: step ?? this.step,
      fields: fields ?? this.fields,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      marketingConsent: marketingConsent ?? this.marketingConsent,
      isBusy: isBusy ?? this.isBusy,
      companyLookupFailed: companyLookupFailed ?? this.companyLookupFailed,
      errorMessage: errorMessage,
      session: session ?? this.session,
    );
  }
}
