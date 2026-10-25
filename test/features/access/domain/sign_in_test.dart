import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  const proof = NetworkProof(nonce: 'nonce', signature: 'signature');
  final password = Password.create('482915');

  group('customer', () {
    test('signs in with the document digits and the password', () async {
      final repository = FakeAuthRepository();
      final signIn = SignIn(
        repository,
        FakeStationNetworkVerifier(proof),
        FakeCredentialVault(stored: 'credential'),
      );

      final session = await signIn.execute(Cpf('529.982.247-25'), password);

      expect(session.userId, 'customer-1');
      expect(repository.attempts, [('52998224725', '482915')]);
      expect(repository.proofs, [null]);
      expect(repository.credentials, [null]);
    });

    test('passes on the lock with its end (RN17)', () async {
      final lockEnd = DateTime.utc(2026, 10, 21, 22, 15);
      final signIn = SignIn(
        FakeAuthRepository(failure: SignInLocked(lockEnd)),
        FakeStationNetworkVerifier(null),
        FakeCredentialVault(),
      );

      await expectLater(
        signIn.execute(Cpf('52998224725'), password),
        throwsA(
          isA<SignInLocked>().having((lock) => lock.until, 'until', lockEnd),
        ),
      );
    });
  });

  group('operator', () {
    test('sends a fresh proof of the station network and the device '
        'credential (RN19A, RN19B)', () async {
      final repository = FakeAuthRepository(role: Role.attendant);
      final signIn = SignIn(
        repository,
        FakeStationNetworkVerifier(proof),
        FakeCredentialVault(stored: 'credential'),
      );

      final session = await signIn.executeAsOperator('ana', password);

      expect(session.role, Role.attendant);
      expect(repository.attempts, [('ana', '482915')]);
      expect(repository.proofs, [same(proof)]);
      expect(repository.credentials, ['credential']);
    });

    test(
      'keeps the credential the server gives to a validated device',
      () async {
        final vault = FakeCredentialVault();
        final signIn = SignIn(
          FakeAuthRepository(
            role: Role.admin,
            issuedCredential: 'new-credential',
          ),
          FakeStationNetworkVerifier(proof),
          vault,
        );

        await signIn.executeAsOperator('ana', password);

        expect(vault.stored, 'new-credential');
      },
    );

    test('keeps the stored credential when the server gives none', () async {
      final vault = FakeCredentialVault(stored: 'credential');
      final signIn = SignIn(
        FakeAuthRepository(role: Role.admin),
        FakeStationNetworkVerifier(null),
        vault,
      );

      await signIn.executeAsOperator('ana', password);

      expect(vault.stored, 'credential');
    });

    test('deletes the credential when the server refuses the access '
        'outside the station network', () async {
      final vault = FakeCredentialVault(stored: 'credential');
      final signIn = SignIn(
        FakeAuthRepository(failure: const OutsideStationNetwork()),
        FakeStationNetworkVerifier(null),
        vault,
      );

      await expectLater(
        signIn.executeAsOperator('ana', password),
        throwsA(isA<OutsideStationNetwork>()),
      );
      expect(vault.stored, isNull);
    });
  });

  group('system user', () {
    test('signs in with the blank user name, the 12 digits and a fresh proof '
        '(RN09, RN16)', () async {
      final repository = FakeAuthRepository(role: Role.system);
      final signIn = SignIn(
        repository,
        FakeStationNetworkVerifier(proof),
        FakeCredentialVault(stored: 'credential'),
      );

      final session = await signIn.executeAsSystem('241020261907');

      expect(session.role, Role.system);
      expect(repository.attempts, [('', '241020261907')]);
      expect(repository.proofs, [same(proof)]);
      expect(repository.credentials, [null]);
    });

    test('refuses a password that is not made of 12 digits', () async {
      final repository = FakeAuthRepository(role: Role.system);
      final signIn = SignIn(
        repository,
        FakeStationNetworkVerifier(proof),
        FakeCredentialVault(),
      );

      for (final password in [
        '482915',
        '24102026190',
        '2410202619071',
        'a41020261907',
      ]) {
        await expectLater(
          signIn.executeAsSystem(password),
          throwsFormatException,
          reason: password,
        );
      }
      expect(repository.attempts, isEmpty);
    });
  });
}
