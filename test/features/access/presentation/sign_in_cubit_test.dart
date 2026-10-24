import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  final now = DateTime.utc(2026, 10, 21, 22);
  late FakeAuthRepository repository;

  SignInCubit cubit({
    Exception? failure,
    NetworkProof? proof,
    String? credential,
  }) {
    repository = FakeAuthRepository(failure: failure);

    final verifier = FakeStationNetworkVerifier(proof);
    final vault = FakeCredentialVault(stored: credential);

    return SignInCubit(
      signIn: SignIn(repository, verifier, vault),
      checkStationNetwork: CheckStationNetwork(verifier, vault),
      now: () => now,
    );
  }

  Future<SignInCubit> signIn({
    String identifier = '529.982.247-25',
    String password = '482915',
    Exception? failure,
  }) async {
    final signIn = cubit(failure: failure)
      ..enterIdentifier(identifier)
      ..enterPassword(password);

    await signIn.signIn();

    return signIn;
  }

  test('signs in with the right document and password (criterion 1)', () async {
    final signedIn = await signIn();

    expect(repository.attempts, [('52998224725', '482915')]);
    expect(signedIn.state.session?.userId, 'customer-1');
    expect(signedIn.state.isBusy, isFalse);
  });

  test('shows the error in the password field and does not send it '
      '(criterion 2)', () async {
    for (final password in ['48291', '4829150', '48a915']) {
      final signedIn = await signIn(password: password);

      expect(
        signedIn.state.passwordError,
        'A senha deve ter 6 números.',
        reason: password,
      );
      expect(repository.attempts, isEmpty, reason: password);
    }
  });

  test('shows the error in the document field and does not send it', () async {
    final signedIn = await signIn(identifier: '529.982.247-24');

    expect(signedIn.state.identifierError, 'Informe um CPF ou CNPJ válido.');
    expect(repository.attempts, isEmpty);
  });

  test('clears the field errors when the customer types again', () async {
    final signedIn = await signIn(identifier: '1', password: '1')
      ..enterIdentifier('52998224725')
      ..enterPassword('482915');

    expect(signedIn.state.identifierError, isNull);
    expect(signedIn.state.passwordError, isNull);
  });

  test('tells that the document or the password is wrong', () async {
    final signedIn = await signIn(failure: const InvalidCredentials());

    expect(signedIn.state.errorMessage, 'CPF ou CNPJ ou senha incorretos.');
    expect(signedIn.state.session, isNull);
  });

  test('shows the time left of the lock (criterion 3)', () async {
    final lockEnd = now.add(const Duration(minutes: 14, seconds: 10));
    final signedIn = await signIn(failure: SignInLocked(lockEnd));

    expect(
      signedIn.state.errorMessage,
      'Login bloqueado por 15 minutos após 5 tentativas erradas. '
      'Tente de novo em 15 min.',
    );
  });

  test('rounds the time left of the lock up to whole minutes', () async {
    final lockEnd = now.add(const Duration(seconds: 20));
    final signedIn = await signIn(failure: SignInLocked(lockEnd));

    expect(signedIn.state.errorMessage, endsWith('Tente de novo em 1 min.'));
  });

  test('tells that the sign-in could not be done', () async {
    final signedIn = await signIn(failure: Exception('offline'));

    expect(
      signedIn.state.errorMessage,
      'Não foi possível entrar. Tente de novo.',
    );
    expect(signedIn.state.isBusy, isFalse);
  });

  group('station network', () {
    test('offers the operator access with the proof of the station network '
        '(HU02 criterion 1)', () async {
      const proof = NetworkProof(nonce: 'nonce', signature: 'signature');
      final signIn = cubit(proof: proof);

      await signIn.checkStationNetwork();

      expect(signIn.state.operatorAccess, isTrue);
      expect(signIn.state.accessMode, AccessMode.customer);
    });

    test('offers the operator access on a validated administrator device '
        '(RF04)', () async {
      final signIn = cubit(credential: 'credential');

      await signIn.checkStationNetwork();

      expect(signIn.state.operatorAccess, isTrue);
    });

    test('keeps only the customer access outside the station network '
        '(HU02 criterion 2)', () async {
      final signIn = cubit();

      await signIn.checkStationNetwork();

      expect(signIn.state.operatorAccess, isFalse);
      expect(signIn.state.errorMessage, isNull);
    });

    test('switches between the customer and the operator access', () async {
      final signIn = cubit()..chooseAccess(AccessMode.operator);

      expect(signIn.state.accessMode, AccessMode.operator);
    });
  });
}
