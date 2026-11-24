import 'package:conecta/features/redemption/domain/confirm_redemption.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/redemption_fakes.dart';

void main() {
  late FakeRedemptionRepository repository;
  late FakeBiometricAuthenticator biometrics;

  ConfirmRedemption confirm({bool recognizes = true}) {
    repository = FakeRedemptionRepository();
    biometrics = FakeBiometricAuthenticator(recognizes: recognizes);

    return ConfirmRedemption(repository, biometrics);
  }

  test('confirms with the biometrics and gives the receipt (HU32 criterion '
      '1, RN40)', () async {
    final result = await confirm().confirm('redemption-1');

    expect(repository.confirmed, ['redemption-1']);
    expect((result as Completed).receipt, sampleReceipt);
  });

  test('confirms the owner with the biometrics or the code of the device, '
      'and not with the biometrics only (HU37 criterion 7)', () async {
    await confirm().confirm('redemption-1');

    expect(biometrics.ownerConfirmations, 1);
    expect(biometrics.prompts, 0);
  });

  test('does not confirm when the biometrics fails (RN40)', () async {
    final confirmation = confirm(recognizes: false);

    await expectLater(
      confirmation.confirm('redemption-1'),
      throwsA(isA<BiometricsNotRecognized>()),
    );
    expect(repository.confirmed, isEmpty);
  });

  test('refuses the redemption (HU32 criterion 3)', () async {
    await confirm().refuse('redemption-1');

    expect(repository.refused, ['redemption-1']);
  });

  test('loads the request that reached the customer', () async {
    expect(await confirm().details('redemption-1'), sampleIncoming);
  });
}
