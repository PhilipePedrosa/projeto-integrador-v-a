import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:flutter/foundation.dart';

@immutable
class SignUpDocument {
  const SignUpDocument({
    this.personType = PersonType.individual,
    this.cpf = '',
    this.cnpj = '',
    this.company,
  });

  final PersonType personType;
  final String cpf;
  final String cnpj;
  final CompanyData? company;

  SignUpDocument copyWith({
    PersonType? personType,
    String? cpf,
    String? cnpj,
    ValueGetter<CompanyData?>? company,
  }) {
    return SignUpDocument(
      personType: personType ?? this.personType,
      cpf: cpf ?? this.cpf,
      cnpj: cnpj ?? this.cnpj,
      company: company == null ? this.company : company(),
    );
  }
}
