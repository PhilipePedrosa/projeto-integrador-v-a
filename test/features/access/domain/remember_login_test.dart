import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/remember_login.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  const login = StoredLogin(identifier: '52998224725', password: '482915');
  late FakePreferencesRepository preferences;
  late FakeCredentialVault vault;
  late FakeBiometricAuthenticator authenticator;

  RememberLogin remember({
    BiometricPreference preference = BiometricPreference.notOffered,
    BiometricKind? kind = BiometricKind.faceId,
    bool recognizes = true,
  }) {
    preferences = FakePreferencesRepository(biometrics: preference);
    vault = FakeCredentialVault();
    authenticator = FakeBiometricAuthenticator(
      kind: kind,
      recognizes: recognizes,
    );

    return RememberLogin(preferences, vault, authenticator);
  }

  group('offer (sd06)', () {
    test('offers the biometrics of the device never offered before', () async {
      expect(await remember().offer(), BiometricKind.faceId);
    });

    test('does not offer again after the user decided', () async {
      for (final preference in [
        BiometricPreference.enabled,
        BiometricPreference.disabled,
      ]) {
        expect(await remember(preference: preference).offer(), isNull);
      }
    });

    test('does not offer on a device without biometrics', () async {
      expect(await remember(kind: null).offer(), isNull);
    });
  });

  test('keeps the login after the biometrics recognizes the user '
      '(RN20, RNF14)', () async {
    final rememberLogin = remember();

    await rememberLogin.accept(login);

    expect(authenticator.prompts, 1);
    expect(vault.login?.identifier, '52998224725');
    expect(vault.login?.password, '482915');
    expect(preferences.biometrics, BiometricPreference.enabled);
  });

  test(
    'keeps nothing when the biometrics does not recognize the user',
    () async {
      final rememberLogin = remember(recognizes: false);

      await rememberLogin.accept(login);

      expect(vault.login, isNull);
      expect(preferences.biometrics, BiometricPreference.notOffered);
    },
  );

  test('records the refusal of the offer', () async {
    final rememberLogin = remember();

    await rememberLogin.decline();

    expect(preferences.biometrics, BiometricPreference.disabled);
    expect(vault.login, isNull);
  });

  test('updates the kept login at each sign-in with the password while the '
      'biometrics is active', () async {
    final active = remember(preference: BiometricPreference.enabled);

    await active.refresh(login);

    expect(vault.login?.password, '482915');
    expect(authenticator.prompts, 0);

    final inactive = remember(preference: BiometricPreference.disabled);

    await inactive.refresh(login);

    expect(vault.login, isNull);
  });
}
