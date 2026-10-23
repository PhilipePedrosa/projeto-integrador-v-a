import 'package:conecta/core/domain/address.dart';
import 'package:flutter/foundation.dart';

@immutable
class SignUpFields {
  const SignUpFields({
    this.cpf = '',
    this.name = '',
    this.lastName = '',
    this.phone = '',
    this.email = '',
    this.postalCode = '',
    this.address,
    this.password = '',
    this.confirmation = '',
  });

  final String cpf;
  final String name;
  final String lastName;
  final String phone;
  final String email;
  final String postalCode;
  final Address? address;
  final String password;
  final String confirmation;

  SignUpFields copyWith({
    String? cpf,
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
      cpf: cpf ?? this.cpf,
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
