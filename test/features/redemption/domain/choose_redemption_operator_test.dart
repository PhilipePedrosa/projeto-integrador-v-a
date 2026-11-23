import 'package:conecta/features/redemption/domain/choose_redemption_operator.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeOperatorAccess access;
  late ChooseRedemptionOperator choose;

  setUp(() {
    access = FakeOperatorAccess();
    choose = ChooseRedemptionOperator(access);
  });

  test('lists the active operators (RN22)', () async {
    expect(await choose.operators(), [ana, joao, rafaelDias, rafaelDuarte]);
  });

  test(
    'the other operator confirms with the own password and the '
    'redemption goes in the name of that operator (HU33 criterion 2)',
    () async {
      final chosen = await choose.confirm(joao, '654321');

      expect(access.attempts, [('joao.frentista', '654321')]);
      expect(chosen.id, 'op-joao');
      expect(chosen.accessToken, 'token-of-joao.frentista');
    },
  );

  test(
    'refuses a password without 6 digits before asking the server',
    () async {
      await expectLater(
        choose.confirm(joao, '12a'),
        throwsA(isA<WrongOperatorPassword>()),
      );
      expect(access.attempts, isEmpty);
    },
  );

  test('ends the session of the operator who confirmed with the password '
      '(RN21)', () async {
    final chosen = await choose.confirm(joao, '654321');

    await choose.release(chosen);

    expect(access.released, ['token-of-joao.frentista']);
  });

  test('keeps the session of the operator signed in on the device', () async {
    await choose.release(ana);

    expect(access.released, isEmpty);
  });
}
