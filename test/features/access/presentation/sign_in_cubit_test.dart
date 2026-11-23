import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/enter_hot_petro_mode.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/sign_in_with_biometrics.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/sign_in_cubit.dart';
import 'package:conecta/features/access/presentation/sign_in_messages.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  final now = DateTime.utc(2026, 10, 21, 22);
  late FakeAuthRepository repository;

  late FakeCredentialVault vault;

  SignInCubit cubit({
    Exception? failure,
    NetworkProof? proof,
    String? credential,
    BiometricPreference biometrics = BiometricPreference.notOffered,
    bool recognizes = true,
    bool temporaryPassword = false,
  }) {
    repository = FakeAuthRepository(
      failure: failure,
      temporaryPassword: temporaryPassword,
    );

    final verifier = FakeStationNetworkVerifier(proof);

    vault = FakeCredentialVault(
      stored: credential,
      login: const StoredLogin(identifier: '52998224725', password: '482915'),
    );

    final signIn = SignIn(repository, verifier, vault);

    return SignInCubit(
      signIn: signIn,
      enterHotPetroMode: EnterHotPetroMode(repository, verifier),
      checkStationNetwork: CheckStationNetwork(verifier, vault),
      signInWithBiometrics: SignInWithBiometrics(
        signIn,
        vault,
        FakeBiometricAuthenticator(recognizes: recognizes),
        FakePreferencesRepository(biometrics: biometrics),
      ),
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
    expect(signedIn.state.login?.identifier, '52998224725');
    expect(signedIn.state.login?.password, '482915');
  });

  test('signs in with the CNPJ of a company, alphanumeric included '
      '(criterion 1, RF01)', () async {
    final numeric = await signIn(identifier: '11.222.333/0001-81');
    final numericAttempts = repository.attempts;
    final alphanumeric = await signIn(identifier: '12.abc.345/01de-35');

    expect(numericAttempts, [('11222333000181', '482915')]);
    expect(numeric.state.session, isNotNull);
    expect(repository.attempts, [('12ABC34501DE35', '482915')]);
    expect(alphanumeric.state.login?.identifier, '12ABC34501DE35');
  });

  test('shows the error in the document field for an invalid CNPJ', () async {
    final signedIn = await signIn(identifier: '12.ABC.345/01DE-36');

    expect(repository.attempts, isEmpty);
    expect(signedIn.state.identifierError, 'Informe um CPF ou CNPJ válido.');
  });

  test(
    'keeps no login for the biometrics while the password is temporary',
    () async {
      final signIn = cubit(temporaryPassword: true)
        ..enterIdentifier('529.982.247-25')
        ..enterPassword('123123');

      await signIn.signIn();

      expect(signIn.state.session, isNotNull);
      expect(signIn.state.login, isNull);
    },
  );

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

  group('biometrics', () {
    test('shows the biometrics when it is active (HU06 criterion 2)', () async {
      final signIn = cubit(biometrics: BiometricPreference.enabled);

      await signIn.checkBiometrics();

      expect(signIn.state.biometricKind, BiometricKind.faceId);
    });

    test(
      'hides the biometrics when it is inactive (HU06 criterion 4)',
      () async {
        final signIn = cubit(biometrics: BiometricPreference.disabled);

        await signIn.checkBiometrics();

        expect(signIn.state.biometricKind, isNull);
      },
    );

    test('signs in with the biometrics, without a login to keep', () async {
      final signIn = cubit(biometrics: BiometricPreference.enabled);

      await signIn.checkBiometrics();
      await signIn.signInWithBiometrics();

      expect(repository.attempts, [('52998224725', '482915')]);
      expect(signIn.state.session?.userId, 'customer-1');
      expect(signIn.state.login, isNull);
      expect(signIn.state.isBusy, isFalse);
    });

    test('keeps the sign-in with the password when the biometrics is '
        'cancelled', () async {
      final signIn = cubit(
        biometrics: BiometricPreference.enabled,
        recognizes: false,
      );

      await signIn.signInWithBiometrics();

      expect(signIn.state.session, isNull);
      expect(signIn.state.isBusy, isFalse);
      expect(signIn.state.errorMessage, isNull);
    });

    test('asks for the password and hides the biometrics when the server '
        'refuses the kept password (HU06 criterion 3)', () async {
      final signIn = cubit(
        biometrics: BiometricPreference.enabled,
        failure: const InvalidCredentials(),
      );

      await signIn.checkBiometrics();
      await signIn.signInWithBiometrics();

      expect(
        signIn.state.errorMessage,
        'A senha mudou. Entre com a senha para usar a biometria de novo.',
      );
      expect(signIn.state.biometricKind, isNull);
      expect(vault.login, isNull);
    });
  });

  test('enters the Hot Petro Mode on the station network (HU34)', () async {
    final signInCubit = cubit(
      proof: const NetworkProof(nonce: 'nonce', signature: 'signature'),
    );

    await signInCubit.enterHotPetroMode();

    expect(signInCubit.state.session!.role, Role.station);
    expect(signInCubit.state.login, isNull);
    expect(signInCubit.state.isBusy, isFalse);
  });

  test(
    'tells that the Hot Petro Mode works only on the station network',
    () async {
      final signInCubit = cubit();

      await signInCubit.enterHotPetroMode();

      expect(signInCubit.state.session, isNull);
      expect(signInCubit.state.errorMessage, SignInCubit.hotPetroOutside);
    },
  );

  group('busy state', () {
    Future<List<bool>> busyWhile(
      SignInCubit signInCubit,
      Future<void> Function() action,
    ) async {
      final busy = <bool>[];
      final subscription = signInCubit.stream.listen(
        (state) => busy.add(state.isBusy),
      );

      await action();
      await pumpEventQueue();
      await subscription.cancel();

      return busy;
    }

    test('stays busy while the password is checked', () async {
      final signInCubit = cubit()
        ..enterIdentifier('529.982.247-25')
        ..enterPassword('482915');

      expect(await busyWhile(signInCubit, signInCubit.signIn), [true, false]);
    });

    test('stays busy while the biometrics signs in', () async {
      final signInCubit = cubit(biometrics: BiometricPreference.enabled);
      await signInCubit.checkBiometrics();

      expect(await busyWhile(signInCubit, signInCubit.signInWithBiometrics), [
        true,
        false,
      ]);
    });

    test('stays busy while the Hot Petro Mode opens', () async {
      final signInCubit = cubit(
        proof: const NetworkProof(nonce: 'nonce', signature: 'signature'),
      );

      expect(await busyWhile(signInCubit, signInCubit.enterHotPetroMode), [
        true,
        false,
      ]);
    });
  });

  test('tells that the sign-in with the biometrics failed', () async {
    final signInCubit = cubit(
      biometrics: BiometricPreference.enabled,
      failure: Exception('offline'),
    );
    await signInCubit.checkBiometrics();

    await signInCubit.signInWithBiometrics();

    expect(signInCubit.state.session, isNull);
    expect(signInCubit.state.errorMessage, signInFailed);
  });
}
