import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/operator_sign_in_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  final now = DateTime.utc(2026, 10, 23, 22);
  late FakeAuthRepository repository;
  late FakeCredentialVault vault;

  Future<OperatorSignInCubit> signIn({
    String username = 'ana',
    String password = '482915',
    Exception? failure,
  }) async {
    repository = FakeAuthRepository(role: Role.attendant, failure: failure);
    vault = FakeCredentialVault(stored: 'credential');

    final cubit =
        OperatorSignInCubit(
            signIn: SignIn(repository, FakeStationNetworkVerifier(null), vault),
            now: () => now,
          )
          ..enterUsername(username)
          ..enterPassword(password);

    await cubit.signIn();

    return cubit;
  }

  test(
    'signs in the operator with the user name and the password (RF02)',
    () async {
      final cubit = await signIn(username: ' ana ');

      expect(repository.attempts, [('ana', '482915')]);
      expect(cubit.state.session?.role, Role.attendant);
      expect(cubit.state.isBusy, isFalse);
      expect(cubit.state.login?.identifier, 'ana');
      expect(cubit.state.login?.password, '482915');
    },
  );

  test('signs in the system user with the blank user name and the 12 digits '
      '(RN09, RN16)', () async {
    final cubit = await signIn(username: ' ', password: '241020261907');

    expect(repository.attempts, [('', '241020261907')]);
    expect(cubit.state.session, isNotNull);
    expect(cubit.state.login, isNull);
  });

  test('asks for the 12 digits when the user name is blank (RN16)', () async {
    final cubit = await signIn(username: '', password: '482915');

    expect(
      cubit.state.passwordError,
      'Com o usuário em branco, a senha tem 12 números.',
    );
    expect(repository.attempts, isEmpty);
  });

  test('asks for a password of 6 numbers (RN16)', () async {
    final cubit = await signIn(password: '4829');

    expect(cubit.state.passwordError, 'A senha deve ter 6 números.');
    expect(repository.attempts, isEmpty);
  });

  test('clears the field errors when the operator types again', () async {
    final cubit = await signIn(password: '1')
      ..enterUsername('ana')
      ..enterPassword('482915');

    expect(cubit.state.passwordError, isNull);
  });

  test('warns that the sign-in must happen on the station network '
      '(criterion 2 and 4)', () async {
    final cubit = await signIn(failure: const OutsideStationNetwork());

    expect(
      cubit.state.errorMessage,
      'O login precisa ser feito na rede do posto.',
    );
    expect(vault.stored, isNull);
  });

  test(
    'tells that the user name or the password is wrong (criterion 5)',
    () async {
      final cubit = await signIn(failure: const InvalidCredentials());

      expect(cubit.state.errorMessage, 'Usuário ou senha incorretos.');
    },
  );

  test('shows the time left of the lock (RN17)', () async {
    final cubit = await signIn(
      failure: SignInLocked(now.add(const Duration(minutes: 9, seconds: 1))),
    );

    expect(
      cubit.state.errorMessage,
      'Login bloqueado por 15 minutos após 5 tentativas erradas. '
      'Tente de novo em 10 min.',
    );
  });

  test('tells that the sign-in could not be done', () async {
    final cubit = await signIn(failure: Exception('offline'));

    expect(cubit.state.errorMessage, 'Não foi possível entrar. Tente de novo.');
    expect(cubit.state.isBusy, isFalse);
  });
}
