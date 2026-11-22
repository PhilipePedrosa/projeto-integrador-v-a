import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';

abstract interface class CustomerRepository {
  Future<Session> register(CustomerRegistration registration);

  Future<bool> marketingConsent();

  Future<void> recordMarketingConsent({required bool granted});

  Future<void> deleteAccount();
}
