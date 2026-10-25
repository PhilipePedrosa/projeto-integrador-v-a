import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/register_admin.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  test('registers an administrator and gives the temporary password (RN08, '
      'RN11)', () async {
    final repository = FakeOperatorRepository();

    final password = await RegisterAdmin(repository)
        .execute(username: 'ana', name: 'Ana Lima', cpf: Cpf('529.982.247-25'));

    final operator = repository.created.single;

    expect(password, '123123');
    expect(operator.username, 'ana');
    expect(operator.name, 'Ana Lima');
    expect(operator.cpf.value, '52998224725');
    expect(operator.role, Role.admin);
  });
}
