import 'package:conecta/features/customer_account/domain/register_customer.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';
import '../../../support/customer_registrations.dart';

void main() {
  late FakeCustomerRepository repository;

  setUp(() => repository = FakeCustomerRepository());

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
