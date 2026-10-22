import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';

class AppDependencies {
  const AppDependencies({
    required this.authRepository,
    required this.customerRepository,
    required this.postalCodeLookup,
  });

  final AuthRepository authRepository;
  final CustomerRepository customerRepository;
  final PostalCodeLookup postalCodeLookup;
}
