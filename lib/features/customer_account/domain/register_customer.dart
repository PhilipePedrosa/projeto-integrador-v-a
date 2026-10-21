import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';

class RegisterCustomer {
  const RegisterCustomer(this._repository);

  final CustomerRepository _repository;

  Future<Session> execute(CustomerRegistration registration) async {
    if (registration.acceptedTermsVersion == null) {
      throw const TermsNotAccepted();
    }

    return _repository.register(registration);
  }
}
