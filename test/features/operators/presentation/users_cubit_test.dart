import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/presentation/users_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  late FakeOperatorRepository repository;

  UsersCubit cubit({Exception? listFailure}) {
    repository = FakeOperatorRepository(listFailure: listFailure);

    return UsersCubit(manageOperators: ManageOperators(repository));
  }

  test('starts with the active operators still loading', () {
    final users = cubit();

    expect(users.state.active, isTrue);
    expect(users.state.operators, isNull);
  });

  test('loads the active operators', () async {
    final users = cubit();

    await users.load();

    expect(users.state.operators!.map((operator) => operator.id), [
      'op-ana',
      'op-joao',
      'op-rafael',
    ]);
  });

  test('switches to the inactive operators (HU21 criterion 1)', () async {
    final users = cubit();
    final states = <bool?>[];
    final subscription = users.stream.listen(
      (state) => states.add(state.operators?.isEmpty),
    );

    await users.chooseSituation(active: false);
    await pumpEventQueue();
    await subscription.cancel();

    expect(states.first, isNull);
    expect(users.state.active, isFalse);
    expect(users.state.operators!.single.id, 'op-carlos');
  });

  test('reloads the list after a change', () async {
    final users = cubit();

    await users.load();
    repository.operators = [sampleOperator()];
    await users.load();

    expect(users.state.operators!.single.id, 'op-joao');
  });

  test('tells when the list does not load', () async {
    final users = cubit(listFailure: Exception('offline'));

    await users.load();

    expect(users.state.operators, isNull);
    expect(users.state.errorMessage, UsersCubit.loadFailed);
  });

  test('clears the failure when the list loads again', () async {
    final users = cubit(listFailure: Exception('offline'));

    await users.load();
    repository.listFailure = null;
    await users.load();

    expect(users.state.errorMessage, isNull);
    expect(users.state.operators, hasLength(3));
  });
}
