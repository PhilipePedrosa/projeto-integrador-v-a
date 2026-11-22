import 'dart:async';

import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/core/domain/profile.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/customer_account/domain/cnpj_lookup.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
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

final sampleAccount = CustomerAccount(
  document: Cpf('52998224725'),
  customerSince: DateTime(2026, 9, 2, 10),
  profile: Profile(
    personType: PersonType.individual,
    name: 'Maria',
    lastName: 'Souza',
    phone: '62999998888',
    email: 'maria@example.com',
    address: sampleAddress,
  ),
);

final sampleCompanyAccount = CustomerAccount(
  document: Cnpj('12ABC34501DE35'),
  customerSince: DateTime(2026, 10, 5, 9),
  profile: const Profile(
    personType: PersonType.company,
    legalName: 'Transportes Cerrado Ltda.',
    tradeName: 'Cerrado Fretes',
    registrationStatus: 'ATIVA',
    phone: '6233334444',
    email: 'frota@example.com',
    address: sampleAddress,
  ),
);

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({CustomerAccount? account})
    : _account = account ?? sampleAccount;

  final _accounts = StreamController<CustomerAccount?>.broadcast();
  CustomerAccount? _account;
  bool offline = false;
  Exception? saveFailure;
  final sent = <ProfileChanges>[];
  final queued = <ProfileChanges>[];
  var synchronizations = 0;

  @override
  Stream<CustomerAccount?> watch() async* {
    yield _account;
    yield* _accounts.stream;
  }

  @override
  Future<void> synchronize() async {
    synchronizations++;

    if (offline) {
      throw Exception('offline');
    }

    sent.addAll(queued);
    queued.clear();
  }

  @override
  Future<SaveOutcome> save(ProfileChanges changes) async {
    if (saveFailure case final failure?) {
      throw failure;
    }

    (offline ? queued : sent).add(changes);
    _apply(changes);

    return offline ? SaveOutcome.queued : SaveOutcome.sent;
  }

  @override
  Future<int> pendingChanges() async => queued.length;

  @override
  Future<DateTime?> lastSynchronizedAt() async => DateTime(2026, 11, 30, 19, 5);

  void _apply(ProfileChanges changes) {
    final current = _account!;

    _account = CustomerAccount(
      document: current.document,
      customerSince: current.customerSince,
      profile: Profile(
        personType: current.profile.personType,
        name: changes.name ?? current.profile.name,
        lastName: changes.lastName ?? current.profile.lastName,
        legalName: current.profile.legalName,
        tradeName: current.profile.tradeName,
        registrationStatus: current.profile.registrationStatus,
        phone: changes.phone,
        email: changes.email,
        address: changes.address,
      ),
    );
    _accounts.add(_account);
  }
}
