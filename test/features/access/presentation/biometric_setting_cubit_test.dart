import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/configure_biometrics.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/biometric_setting_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late FakePreferencesRepository preferences;
  late FakeCredentialVault vault;

  BiometricSettingCubit cubit({
    BiometricPreference preference = BiometricPreference.enabled,
  }) {
    preferences = FakePreferencesRepository(biometrics: preference);
    vault = FakeCredentialVault(
      login: const StoredLogin(identifier: 'ana', password: '482915'),
    );

    return BiometricSettingCubit(
      configureBiometrics: ConfigureBiometrics(
        preferences,
        vault,
        FakeBiometricAuthenticator(kind: BiometricKind.touchId),
      ),
    );
  }

  test('loads the biometrics of the device and whether it is active', () async {
    final setting = cubit();

    await setting.load();

    expect(setting.state.kind, BiometricKind.touchId);
    expect(setting.state.enabled, isTrue);
  });

  test('deactivates the biometrics (RF48)', () async {
    final setting = cubit();

    await setting.load();
    await setting.setEnabled(enabled: false);

    expect(setting.state.enabled, isFalse);
    expect(preferences.biometrics, BiometricPreference.disabled);
    expect(vault.login, isNull);
  });

  test('activates the biometrics', () async {
    final setting = cubit(preference: BiometricPreference.disabled);

    await setting.setEnabled(enabled: true);

    expect(setting.state.enabled, isTrue);
    expect(preferences.biometrics, BiometricPreference.enabled);
  });
}
