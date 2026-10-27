import 'package:conecta/features/access/domain/biometric_authenticator.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';

class ConfigureBiometrics {
  const ConfigureBiometrics(
    this._preferences,
    this._vault,
    this._authenticator,
  );

  final PreferencesRepository _preferences;
  final CredentialVault _vault;
  final BiometricAuthenticator _authenticator;

  Future<BiometricKind?> availableKind() => _authenticator.availableKind();

  Future<bool> isEnabled() async {
    return await _preferences.biometricPreference() ==
        BiometricPreference.enabled;
  }

  Future<void> enable() {
    return _preferences.setBiometricPreference(BiometricPreference.enabled);
  }

  Future<void> disable() async {
    await _preferences.setBiometricPreference(BiometricPreference.disabled);
    await _vault.deleteLogin();
  }
}
