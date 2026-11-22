import 'package:conecta/features/customer_account/domain/manage_marketing_consent.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';

void main() {
  test('reads the current choice about the promotions', () async {
    final repository = FakeCustomerRepository(consent: true);

    expect(await ManageMarketingConsent(repository).current(), isTrue);
  });

  test('records the authorization and the revocation (HU11 criteria 1 and '
      '2)', () async {
    final repository = FakeCustomerRepository();
    final consent = ManageMarketingConsent(repository);

    await consent.change(granted: true);
    await consent.change(granted: false);

    expect(repository.consentChanges, [true, false]);
  });
}
