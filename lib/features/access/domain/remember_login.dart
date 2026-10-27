import 'package:conecta/features/access/domain/biometric_authenticator.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';
import 'package:conecta/features/access/domain/stored_login.dart';

class RememberLogin {
  const RememberLogin(this._preferences, this._vault, this._authenticator);

  final PreferencesRepository _preferences;
  final CredentialVault _vault;
  final BiometricAuthenticator _authenticator;

  Future<BiometricKind?> offer() async {
    final preference = await _preferences.biometricPreference();

    return preference == BiometricPreference.notOffered
        ? _authenticator.availableKind()
        : null;
  }

  Future<void> accept(StoredLogin login) async {
    if (await _authenticator.authenticate()) {
      await _vault.saveLogin(login);
      await _preferences.setBiometricPreference(BiometricPreference.enabled);
    }
  }

  Future<void> decline() {
    return _preferences.setBiometricPreference(BiometricPreference.disabled);
  }

  Future<void> refresh(StoredLogin login) async {
    final preference = await _preferences.biometricPreference();

    if (preference == BiometricPreference.enabled) {
      await _vault.saveLogin(login);
    }
  }
}
