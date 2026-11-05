import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';

abstract interface class CnpjLookup {
  Future<CompanyData> lookUp(Cnpj cnpj);
}
