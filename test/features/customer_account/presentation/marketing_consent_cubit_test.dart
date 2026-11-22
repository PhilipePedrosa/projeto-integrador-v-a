import 'package:conecta/features/customer_account/domain/manage_marketing_consent.dart';
import 'package:conecta/features/customer_account/presentation/marketing_consent_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';

void main() {
  late FakeCustomerRepository repository;

  MarketingConsentCubit cubit({bool consent = false}) {
    repository = FakeCustomerRepository(consent: consent);

    return MarketingConsentCubit(
      manageMarketingConsent: ManageMarketingConsent(repository),
    );
  }

  test('starts without a choice and then shows the current one', () async {
    final consent = cubit(consent: true);

    expect(consent.state.granted, isNull);

    await consent.load();

    expect(consent.state.granted, isTrue);
  });

  test('records the new choice and keeps it on the switch (HU11)', () async {
    final consent = cubit();
    await consent.load();
    final busy = <bool>[];
    final subscription = consent.stream.listen(
      (state) => busy.add(state.isBusy),
    );

    await consent.change(granted: true);
    await pumpEventQueue();
    await subscription.cancel();

    expect(repository.consentChanges, [true]);
    expect(busy, [true, false]);
    expect(consent.state.granted, isTrue);
  });

  test('goes back to the previous choice when the server fails', () async {
    final consent = cubit();
    await consent.load();
    repository.consentFailure = Exception('offline');

    await consent.change(granted: true);

    expect(consent.state.granted, isFalse);
    expect(consent.state.errorMessage, MarketingConsentCubit.changeFailed);
  });
}
