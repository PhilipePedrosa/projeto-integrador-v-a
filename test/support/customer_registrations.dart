import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';

const sampleAddress = Address(
  postalCode: '74000000',
  street: 'Avenida Goiás',
  district: 'Setor Central',
  city: 'Goiânia',
  state: 'GO',
);

CustomerRegistration sampleRegistration({
  String? acceptedTermsVersion = '1.0',
}) {
  return CustomerRegistration(
    cpf: Cpf('529.982.247-25'),
    name: 'Maria',
    lastName: 'Souza',
    phone: '62999998888',
    email: 'maria@example.com',
    address: sampleAddress,
    password: Password.create('482915'),
    acceptedTermsVersion: acceptedTermsVersion,
    marketingConsent: false,
  );
}
