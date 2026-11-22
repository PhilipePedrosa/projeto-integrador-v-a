import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/customer_account/domain/cnpj_lookup.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';

import 'customer_registrations.dart';

class FakeCustomerRepository implements CustomerRepository {
  FakeCustomerRepository({this.failure, this.consent = false});

  final Exception? failure;
  final registrations = <CustomerRegistration>[];
  bool consent;
  Exception? consentFailure;
  final consentChanges = <bool>[];
  Exception? deletionFailure;
  var deleted = 0;

  @override
  Future<void> deleteAccount() async {
    if (deletionFailure case final failure?) {
      throw failure;
    }

    deleted++;
  }

  @override
  Future<bool> marketingConsent() async => consent;

  @override
  Future<void> recordMarketingConsent({required bool granted}) async {
    if (consentFailure case final failure?) {
      throw failure;
    }

    consentChanges.add(granted);
    consent = granted;
  }

  @override
  Future<Session> register(CustomerRegistration registration) async {
    registrations.add(registration);

    if (failure case final failure?) {
      throw failure;
    }

    return const Session(userId: 'new-user', role: Role.customer);
  }
}

class FakePostalCodeLookup implements PostalCodeLookup {
  FakePostalCodeLookup({this.failure});

  final Exception? failure;

  @override
  Future<Address> lookUp(String postalCode) async {
    if (failure case final failure?) {
      throw failure;
    }

    return postalCode == sampleAddress.postalCode
        ? sampleAddress
        : throw const PostalCodeNotFound();
  }
}

class FakeCnpjLookup implements CnpjLookup {
  FakeCnpjLookup({this.failure});

  static const knownCnpj = '12ABC34501DE35';

  Exception? failure;
  final requested = <String>[];

  @override
  Future<CompanyData> lookUp(Cnpj cnpj) async {
    requested.add(cnpj.value);

    if (failure case final failure?) {
      throw failure;
    }

    return cnpj.value == knownCnpj ? sampleCompany : throw const CnpjNotFound();
  }
}
