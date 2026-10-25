import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/change_temporary_password.dart';
import 'package:conecta/features/access/presentation/change_password_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late FakeAuthRepository repository;

  Future<ChangePasswordCubit> save({
    String newPassword = '482915',
    String confirmation = '482915',
    Exception? failure,
  }) async {
    repository = FakeAuthRepository(role: Role.admin, changeFailure: failure);

    final cubit =
        ChangePasswordCubit(changePassword: ChangeTemporaryPassword(repository))
          ..enterNewPassword(newPassword)
          ..enterConfirmation(confirmation);

    await cubit.save();

    return cubit;
  }

  test('changes the password and keeps the new session (RF07)', () async {
    final cubit = await save();

    expect(repository.changedPasswords, ['482915']);
    expect(cubit.state.session?.role, Role.admin);
    expect(cubit.state.isBusy, isFalse);
  });

  test('asks for a new password of 6 numbers (RN14)', () async {
    final cubit = await save(newPassword: '4829', confirmation: '4829');

    expect(cubit.state.newPasswordError, 'A senha deve ter 6 números.');
    expect(repository.changedPasswords, isEmpty);
  });

  test('refuses 123123 as the new password (criterion 2, RN13)', () async {
    final cubit = await save(newPassword: '123123', confirmation: '123123');

    expect(cubit.state.newPasswordError, 'A nova senha não pode ser 123123.');
    expect(cubit.state.session, isNull);
  });

  test('shows the mismatch in the confirmation field (criterion 3)', () async {
    final cubit = await save(confirmation: '482916');

    expect(cubit.state.confirmationError, 'As senhas não conferem.');
    expect(cubit.state.newPasswordError, isNull);
    expect(repository.changedPasswords, isEmpty);
  });

  test('clears the field errors when the operator types again', () async {
    final cubit = await save(confirmation: '1')
      ..enterConfirmation('482915');

    expect(cubit.state.confirmationError, isNull);
  });

  test('warns when the change fails', () async {
    final cubit = await save(failure: Exception('offline'));

    expect(
      cubit.state.errorMessage,
      'Não foi possível trocar a senha. Tente de novo.',
    );
    expect(cubit.state.isBusy, isFalse);
    expect(cubit.state.session, isNull);
  });
}
