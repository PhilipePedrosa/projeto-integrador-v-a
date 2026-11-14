import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/customer_account/domain/account_holder.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';

const sampleAddress = Address(
  postalCode: '74000000',
  street: 'Avenida Goiás',
  district: 'Setor Central',
  city: 'Goiânia',
  state: 'GO',
);

const sampleCompany = CompanyData(
  legalName: 'Transportes Cerrado Ltda.',
  tradeName: 'Cerrado Log',
  registrationStatus: 'Ativa',
);

CustomerRegistration sampleRegistration({
  String? acceptedTermsVersion = '1.0',
}) {
  return _registration(
    IndividualHolder(
      cpf: Cpf('529.982.247-25'),
      name: 'Maria',
      lastName: 'Souza',
    ),
    acceptedTermsVersion,
  );
}

CustomerRegistration sampleCompanyRegistration({
  CompanyData company = sampleCompany,
}) {
  return _registration(
    CompanyHolder(cnpj: Cnpj('12.ABC.345/01DE-35'), data: company),
    '1.0',
  );
}

CustomerRegistration _registration(
  AccountHolder holder,
  String? acceptedTermsVersion,
) {
  return CustomerRegistration(
    holder: holder,
    phone: '62999998888',
    email: 'maria@example.com',
    address: sampleAddress,
    password: Password.create('482915'),
    acceptedTermsVersion: acceptedTermsVersion,
    marketingConsent: false,
  );
}
