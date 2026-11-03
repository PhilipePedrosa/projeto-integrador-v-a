import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  late FakeOperatorRepository repository;

  Future<OperatorRegistrationCubit> register({
    String username = 'ana',
    String name = 'Ana Lima',
    String cpf = '529.982.247-25',
    Role role = Role.admin,
    Exception? failure,
  }) async {
    repository = FakeOperatorRepository(failure: failure);

    final cubit =
        OperatorRegistrationCubit(
            registerOperator: RegisterOperator(repository),
            role: role,
          )
          ..enterUsername(username)
          ..enterName(name)
          ..enterCpf(cpf);

    await cubit.register();

    return cubit;
  }

  test('registers the administrator and keeps the temporary password '
      '(HU04 criterion 4)', () async {
    final cubit = await register(username: ' Ana ');

    expect(repository.created.single.username, 'ana');
    expect(repository.created.single.role, Role.admin);
    expect(cubit.state.temporaryPassword, '123123');
    expect(cubit.state.isBusy, isFalse);
  });

  test('checks every field before sending', () async {
    final cubit = await register(username: 'a b', name: ' ', cpf: '111');

    expect(
      cubit.state.usernameError,
      'Use de 3 a 30 letras minúsculas, números, ponto, hífen ou sublinhado, '
      'começando por uma letra.',
    );
    expect(cubit.state.nameError, 'Informe o nome.');
    expect(cubit.state.cpfError, 'Informe um CPF válido.');
    expect(repository.created, isEmpty);
  });

  test('points the user name or the CPF of another operator (RN05)', () async {
    final takenName = await register(
      failure: const DuplicatedOperatorField(OperatorField.username),
    );
    final takenCpf = await register(
      failure: const DuplicatedOperatorField(OperatorField.cpf),
    );

    expect(
      takenName.state.usernameError,
      'Este nome de usuário já pertence a outro operador.',
    );
    expect(takenCpf.state.cpfError, 'Este CPF já pertence a outro operador.');
  });

  test('tells that the registration could not be done', () async {
    final cubit = await register(failure: Exception('offline'));

    expect(
      cubit.state.errorMessage,
      'Não foi possível cadastrar. Tente de novo.',
    );
    expect(cubit.state.isBusy, isFalse);
  });

  test('starts with the given role and lets the administrator choose another '
      '(T34)', () async {
    repository = FakeOperatorRepository();

    final cubit = OperatorRegistrationCubit(
      registerOperator: RegisterOperator(repository),
      role: Role.attendant,
    );

    expect(cubit.state.role, Role.attendant);

    cubit
      ..chooseRole(Role.admin)
      ..enterUsername('bruno')
      ..enterName('Bruno Reis')
      ..enterCpf('529.982.247-25');
    await cubit.register();

    expect(repository.created.single.role, Role.admin);
  });
}
