import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:flutter/foundation.dart';

@immutable
class SignUpFields {
  const SignUpFields({
    this.personType = PersonType.individual,
    this.cpf = '',
    this.cnpj = '',
    this.company,
    this.name = '',
    this.lastName = '',
    this.phone = '',
    this.email = '',
    this.postalCode = '',
    this.address,
    this.password = '',
    this.confirmation = '',
  });

  final PersonType personType;
  final String cpf;
  final String cnpj;
  final CompanyData? company;
  final String name;
  final String lastName;
  final String phone;
  final String email;
  final String postalCode;
  final Address? address;
  final String password;
  final String confirmation;

  SignUpFields copyWith({
    PersonType? personType,
    String? cpf,
    String? cnpj,
    ValueGetter<CompanyData?>? company,
    String? name,
    String? lastName,
    String? phone,
    String? email,
    String? postalCode,
    ValueGetter<Address?>? address,
    String? password,
    String? confirmation,
  }) {
    return SignUpFields(
      personType: personType ?? this.personType,
      cpf: cpf ?? this.cpf,
      cnpj: cnpj ?? this.cnpj,
      company: company == null ? this.company : company(),
      name: name ?? this.name,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      postalCode: postalCode ?? this.postalCode,
      address: address == null ? this.address : address(),
      password: password ?? this.password,
      confirmation: confirmation ?? this.confirmation,
    );
  }
}
