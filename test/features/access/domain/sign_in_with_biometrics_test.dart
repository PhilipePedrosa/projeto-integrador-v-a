import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/sign_in_with_biometrics.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  const login = StoredLogin(identifier: 'ana', password: '482915');
  const proof = NetworkProof(nonce: 'nonce', signature: 'signature');
  late FakeAuthRepository repository;
  late FakeCredentialVault vault;
  late FakeBiometricAuthenticator authenticator;

  SignInWithBiometrics signIn({
    BiometricPreference preference = BiometricPreference.enabled,
    StoredLogin? stored = login,
    BiometricKind? kind = BiometricKind.faceId,
    bool recognizes = true,
    Exception? failure,
    String? issuedCredential,
  }) {
    repository = FakeAuthRepository(
      role: Role.admin,
      failure: failure,
      issuedCredential: issuedCredential,
    );
    vault = FakeCredentialVault(stored: 'credential', login: stored);
    authenticator = FakeBiometricAuthenticator(
      kind: kind,
      recognizes: recognizes,
    );

    return SignInWithBiometrics(
      SignIn(repository, FakeStationNetworkVerifier(proof), vault),
      vault,
      authenticator,
      FakePreferencesRepository(biometrics: preference),
    );
  }

  group('available kind', () {
    test(
      'shows the biometrics when it is active and a login is kept',
      () async {
        expect(await signIn().availableKind(), BiometricKind.faceId);
      },
    );

    test('hides the biometrics when it is inactive, without a kept login or '
        'on a device without biometrics (criterion 4)', () async {
      expect(
        await signIn(preference: BiometricPreference.disabled).availableKind(),
        isNull,
      );
      expect(await signIn(stored: null).availableKind(), isNull);
      expect(await signIn(kind: null).availableKind(), isNull);
    });
  });

  test('signs in with the kept login after the biometrics recognizes the '
      'user (sd09, criterion 2)', () async {
    final session = await signIn().execute();

    expect(authenticator.prompts, 1);
    expect(repository.attempts, [('ana', '482915')]);
    expect(repository.proofs, [same(proof)]);
    expect(repository.credentials, ['credential']);
    expect(session?.role, Role.admin);
  });

  test('keeps the device credential that the server issues (RN19B)', () async {
    await signIn(issuedCredential: 'new-credential').execute();

    expect(vault.stored, 'new-credential');
  });

  test('keeps the sign-in with the password when the biometrics does not '
      'recognize the user', () async {
    final session = await signIn(recognizes: false).execute();

    expect(session, isNull);
    expect(repository.attempts, isEmpty);
  });

  test('deletes the kept login when the server refuses the password '
      '(criterion 3)', () async {
    final biometrics = signIn(failure: const InvalidCredentials());

    await expectLater(biometrics.execute(), throwsA(isA<InvalidCredentials>()));
    expect(vault.login, isNull);
  });

  test(
    'deletes only the device credential outside the station network',
    () async {
      final biometrics = signIn(failure: const OutsideStationNetwork());

      await expectLater(
        biometrics.execute(),
        throwsA(isA<OutsideStationNetwork>()),
      );
      expect(vault.stored, isNull);
      expect(vault.login, isNotNull);
    },
  );
}
