import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  late FakeOperatorRepository repository;
  late ManageOperators manageOperators;

  setUp(() {
    repository = FakeOperatorRepository();
    manageOperators = ManageOperators(repository);
  });

  test(
    'lists only the operators of the chosen situation (HU21 criterion 1)',
    () async {
      final active = await manageOperators.list(active: true);
      final inactive = await manageOperators.list(active: false);

      expect(active.map((operator) => operator.name), [
        'Ana Lima',
        'João Pereira',
        'Rafael Dias',
      ]);
      expect(inactive.map((operator) => operator.name), ['Carlos Mendes']);
    },
  );

  test(
    'changes the name without the outer spaces and the role (RF38)',
    () async {
      final changed = await manageOperators.update(
        sampleOperator(),
        name: '  João P. Pereira ',
        role: Role.admin,
      );

      expect(repository.changes, ['update op-joao João P. Pereira admin']);
      expect(changed.name, 'João P. Pereira');
      expect(changed.role, Role.admin);
      expect(changed.username, 'joao.frentista');
    },
  );

  test('inactivates and reactivates the operator (RF39)', () async {
    final inactive = await manageOperators.setActive(
      sampleOperator(),
      active: false,
    );
    final active = await manageOperators.setActive(inactive, active: true);

    expect(repository.changes, ['inactivate op-joao', 'reactivate op-joao']);
    expect(inactive.active, isFalse);
    expect(active.active, isTrue);
  });

  test('resets the password and gives the temporary password (HU22 '
      'criterion 1, RN12)', () async {
    final password = await manageOperators.resetPassword(sampleOperator());

    expect(repository.changes, ['reset op-joao']);
    expect(password, '123123');
  });
}
