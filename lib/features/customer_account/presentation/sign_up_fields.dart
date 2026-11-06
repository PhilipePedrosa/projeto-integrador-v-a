import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_document.dart';
import 'package:flutter/foundation.dart';

@immutable
class SignUpFields {
  const SignUpFields({
    this.document = const SignUpDocument(),
    this.name = '',
    this.lastName = '',
    this.phone = '',
    this.email = '',
    this.postalCode = '',
    this.address,
    this.password = '',
    this.confirmation = '',
  });

  final SignUpDocument document;
  final String name;
  final String lastName;
  final String phone;
  final String email;
  final String postalCode;
  final Address? address;
  final String password;
  final String confirmation;

  PersonType get personType => document.personType;

  String get cpf => document.cpf;

  String get cnpj => document.cnpj;

  CompanyData? get company => document.company;

  SignUpFields copyWith({
    SignUpDocument? document,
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
      document: document ?? this.document,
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
