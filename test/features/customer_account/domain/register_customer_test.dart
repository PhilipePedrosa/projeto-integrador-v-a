import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/register_customer.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_registrations.dart';

class RecordingRepository implements CustomerRepository {
  final registrations = <CustomerRegistration>[];

  @override
  Future<Session> register(CustomerRegistration registration) async {
    registrations.add(registration);

    return const Session(userId: 'new-user', role: Role.customer);
  }
}

void main() {
  late RecordingRepository repository;

  setUp(() => repository = RecordingRepository());

  test('registers the customer when the terms were accepted', () async {
    final session = await RegisterCustomer(repository)
        .execute(sampleRegistration());

    expect(session.userId, 'new-user');
    expect(repository.registrations, hasLength(1));
  });

  test('does not register the customer without the terms (RN53)', () async {
    final registration = sampleRegistration(acceptedTermsVersion: null);

    await expectLater(
      RegisterCustomer(repository).execute(registration),
      throwsA(isA<TermsNotAccepted>()),
    );
    expect(repository.registrations, isEmpty);
  });
}
