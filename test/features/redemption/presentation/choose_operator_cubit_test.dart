import 'package:conecta/features/redemption/domain/choose_redemption_operator.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:conecta/features/redemption/presentation/choose_operator_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late FakeOperatorAccess access;

  ChooseOperatorCubit cubit({Exception? failure}) {
    access = FakeOperatorAccess(failure: failure);

    return ChooseOperatorCubit(
      chooseRedemptionOperator: ChooseRedemptionOperator(access),
      currentUserId: ana.id,
    );
  }

  test('loads the operators and finds the signed in one', () async {
    final choose = cubit();

    await choose.load();

    expect(choose.state.operators, [ana, joao, rafaelDias, rafaelDuarte]);
    expect(choose.state.current, ana);
  });

  test(
    'keeps the redemption with the signed in operator (HU33 criterion 1)',
    () async {
      final choose = cubit();

      await choose.load();
      choose.useCurrent();

      expect(choose.state.chosen, ana);
      expect(access.attempts, isEmpty);
    },
  );

  test('confirms the other operator once the 6 digits are typed '
      '(HU33 criterion 2)', () async {
    final choose = cubit();

    await choose.load();
    choose.select(joao);
    await choose.enterPassword('65432');

    expect(access.attempts, isEmpty);
    expect(choose.state.password, '65432');

    await choose.enterPassword('654321');

    expect(choose.state.chosen?.accessToken, 'token-of-joao.frentista');
  });

  test('clears the password and tells it was wrong', () async {
    final choose = cubit();

    await choose.load();
    choose.select(joao);
    await choose.enterPassword('111111');

    expect(choose.state.chosen, isNull);
    expect(choose.state.password, isEmpty);
    expect(choose.state.errorMessage, ChooseOperatorCubit.wrongPassword);
  });

  test('tells until when the operator is locked', () async {
    final choose = cubit(
      failure: OperatorLocked(DateTime(2026, 11, 24, 14, 32)),
    );

    await choose.load();
    choose.select(joao);
    await choose.enterPassword('654321');

    expect(
      choose.state.errorMessage,
      'Muitas tentativas erradas. Tente de novo às 14h32.',
    );
  });

  test('tells that the operator may not redeem now', () async {
    final choose = cubit(failure: const OperatorRefused());

    await choose.load();
    choose.select(joao);
    await choose.enterPassword('654321');

    expect(choose.state.errorMessage, ChooseOperatorCubit.refused);
  });

  test('tells when the server is not reachable', () async {
    final choose = cubit(failure: Exception('offline'));

    await choose.load();
    choose.select(joao);
    await choose.enterPassword('654321');

    expect(choose.state.errorMessage, ChooseOperatorCubit.offline);
  });

  test('starts the password again for another operator', () async {
    final choose = cubit();

    await choose.load();
    choose.select(joao);
    await choose.enterPassword('111111');
    choose.select(rafaelDias);

    expect(choose.state.selected, rafaelDias);
    expect(choose.state.errorMessage, isNull);
  });

  test('stays busy while the server checks the password', () async {
    final choose = cubit();
    final busy = <bool>[];

    await choose.load();
    choose.select(joao);
    final subscription = choose.stream.listen(
      (state) => busy.add(state.isBusy),
    );
    await choose.enterPassword('654321');
    await pumpEventQueue();
    await subscription.cancel();

    expect(busy, [false, true, false]);
  });
}
