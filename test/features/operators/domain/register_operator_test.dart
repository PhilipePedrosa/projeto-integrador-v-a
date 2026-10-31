import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  test('registers an operator with the role and gives the temporary password '
      '(RF37, RN11)', () async {
    final repository = FakeOperatorRepository();

    for (final role in [Role.admin, Role.attendant]) {
      final password = await RegisterOperator(repository).execute(
        username: 'ana',
        name: 'Ana Lima',
        cpf: Cpf('529.982.247-25'),
        role: role,
      );

      expect(password, '123123');
    }

    final [admin, attendant] = repository.created;

    expect(admin.username, 'ana');
    expect(admin.name, 'Ana Lima');
    expect(admin.cpf.value, '52998224725');
    expect(admin.role, Role.admin);
    expect(attendant.role, Role.attendant);
  });
}
