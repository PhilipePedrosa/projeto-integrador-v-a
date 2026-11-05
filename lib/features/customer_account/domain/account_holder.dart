import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/document.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';

sealed class AccountHolder {
  const AccountHolder();

  Document get document;
}

final class IndividualHolder extends AccountHolder {
  const IndividualHolder({
    required this.cpf,
    required this.name,
    required this.lastName,
  });

  final Cpf cpf;
  final String name;
  final String lastName;

  @override
  Document get document => cpf;
}

final class CompanyHolder extends AccountHolder {
  const CompanyHolder({required this.cnpj, required this.data});

  final Cnpj cnpj;
  final CompanyData data;

  @override
  Document get document => cnpj;
}
