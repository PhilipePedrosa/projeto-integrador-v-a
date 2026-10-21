import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';

class CustomerRegistration {
  const CustomerRegistration({
    required this.cpf,
    required this.name,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.address,
    required this.password,
    required this.acceptedTermsVersion,
    required this.marketingConsent,
  });

  final Cpf cpf;
  final String name;
  final String lastName;
  final String phone;
  final String email;
  final Address address;
  final Password password;
  final String? acceptedTermsVersion;
  final bool marketingConsent;
}
