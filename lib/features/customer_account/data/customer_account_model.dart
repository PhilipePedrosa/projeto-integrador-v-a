import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/parse_document.dart';
import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/core/domain/profile.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';

typedef Json = Map<String, Object?>;

class CustomerAccountModel {
  const CustomerAccountModel({required this.user, required this.profile});

  final Json user;
  final Json profile;

  CustomerAccount toEntity() {
    return CustomerAccount(
      document: parseDocument(user['identifier']! as String),
      customerSince: DateTime.parse(user['created_at']! as String),
      profile: Profile(
        personType: profile['person_type'] == 'PJ'
            ? PersonType.company
            : PersonType.individual,
        name: profile['name'] as String?,
        lastName: profile['last_name'] as String?,
        legalName: profile['legal_name'] as String?,
        tradeName: profile['trade_name'] as String?,
        registrationStatus: profile['registration_status'] as String?,
        phone: profile['phone'] as String?,
        email: profile['email'] as String?,
        address: Address(
          postalCode: profile['postal_code']! as String,
          street: profile['street']! as String,
          district: profile['district']! as String,
          city: profile['city']! as String,
          state: profile['state']! as String,
        ),
      ),
    );
  }
}
