import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/features/customer_account/domain/account_holder.dart';

class CustomerRegistration {
  const CustomerRegistration({
    required this.holder,
    required this.phone,
    required this.email,
    required this.address,
    required this.password,
    required this.acceptedTermsVersion,
    required this.marketingConsent,
  });

  final AccountHolder holder;
  final String phone;
  final String email;
  final Address address;
  final Password password;
  final String? acceptedTermsVersion;
  final bool marketingConsent;
}
