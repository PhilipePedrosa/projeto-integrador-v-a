import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/presentation/operator_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  late FakeOperatorRepository repository;

  OperatorDetailCubit cubit({bool active = true, Exception? failure}) {
    repository = FakeOperatorRepository(failure: failure);

    return OperatorDetailCubit(
      manageOperators: ManageOperators(repository),
      operator: sampleOperator(active: active),
    );
  }

  test('shows the chosen operator', () {
    final detail = cubit();

    expect(detail.state.operator.id, 'op-joao');
    expect(detail.state.isBusy, isFalse);
  });

  test('inactivates the operator (HU21 criterion 2)', () async {
    final detail = cubit();
    final busy = <bool>[];
    final subscription = detail.stream.listen(
      (state) => busy.add(state.isBusy),
    );

    await detail.setActive(active: false);
    await pumpEventQueue();
    await subscription.cancel();

    expect(repository.changes, ['inactivate op-joao']);
    expect(busy, [true, false]);
    expect(detail.state.operator.active, isFalse);
  });

  test('reactivates the operator (HU21 criterion 3)', () async {
    final detail = cubit(active: false);

    await detail.setActive(active: true);

    expect(repository.changes, ['reactivate op-joao']);
    expect(detail.state.operator.active, isTrue);
  });

  test('tells that the administrator does not change the own access', () async {
    final detail = cubit(failure: const OwnAccessUnchangeable());

    await detail.setActive(active: false);

    expect(detail.state.errorMessage, OperatorDetailCubit.ownAccess);
    expect(detail.state.operator.active, isTrue);
    expect(detail.state.isBusy, isFalse);
  });

  test('tells when the change fails', () async {
    final detail = cubit(failure: Exception('offline'));

    await detail.setActive(active: false);

    expect(detail.state.errorMessage, OperatorDetailCubit.changeFailed);
  });

  test('shows the operator changed in the edition', () async {
    final detail = cubit(failure: Exception('offline'));

    await detail.setActive(active: false);
    detail.show(sampleOperator(name: 'João P. Pereira', role: Role.admin));

    expect(detail.state.operator.name, 'João P. Pereira');
    expect(detail.state.operator.role, Role.admin);
    expect(detail.state.errorMessage, isNull);
  });

  test('resets the password and keeps the temporary password to show '
      '(HU22 criterion 1)', () async {
    final detail = cubit();
    final busy = <bool>[];
    final subscription = detail.stream.listen(
      (state) => busy.add(state.isBusy),
    );

    await detail.resetPassword();
    await pumpEventQueue();
    await subscription.cancel();

    expect(repository.changes, ['reset op-joao']);
    expect(busy, [true, false]);
    expect(detail.state.temporaryPassword, '123123');
    expect(detail.state.operator.id, 'op-joao');
  });

  test('shows why the reset was refused', () async {
    final detail = cubit(failure: const OwnAccessUnchangeable());

    await detail.resetPassword();

    expect(detail.state.temporaryPassword, isNull);
    expect(detail.state.errorMessage, OperatorDetailCubit.ownAccess);
  });

  test('shows that the reset failed', () async {
    final detail = cubit(failure: Exception('offline'));

    await detail.resetPassword();

    expect(detail.state.temporaryPassword, isNull);
    expect(detail.state.errorMessage, OperatorDetailCubit.changeFailed);
  });
}
