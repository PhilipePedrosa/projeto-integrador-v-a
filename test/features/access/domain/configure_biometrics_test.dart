import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/configure_biometrics.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late FakePreferencesRepository preferences;
  late FakeCredentialVault vault;

  ConfigureBiometrics configure({
    BiometricPreference preference = BiometricPreference.enabled,
    BiometricKind? kind = BiometricKind.touchId,
  }) {
    preferences = FakePreferencesRepository(biometrics: preference);
    vault = FakeCredentialVault(
      login: const StoredLogin(identifier: 'ana', password: '482915'),
    );

    return ConfigureBiometrics(
      preferences,
      vault,
      FakeBiometricAuthenticator(kind: kind),
    );
  }

  test(
    'reads the biometrics of the device and whether it is active (RF48)',
    () async {
      final active = configure();

      expect(await active.availableKind(), BiometricKind.touchId);
      expect(await active.isEnabled(), isTrue);
      expect(
        await configure(preference: BiometricPreference.notOffered).isEnabled(),
        isFalse,
      );
      expect(await configure(kind: null).availableKind(), isNull);
    },
  );

  test('activates the biometrics', () async {
    await configure(preference: BiometricPreference.disabled).enable();

    expect(preferences.biometrics, BiometricPreference.enabled);
  });

  test(
    'deactivates the biometrics and deletes the kept login (criterion 4)',
    () async {
      await configure().disable();

      expect(preferences.biometrics, BiometricPreference.disabled);
      expect(vault.login, isNull);
    },
  );
}
