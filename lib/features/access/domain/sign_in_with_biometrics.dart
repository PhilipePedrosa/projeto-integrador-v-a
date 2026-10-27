import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/biometric_authenticator.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';
import 'package:conecta/features/access/domain/sign_in.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';

class SignInWithBiometrics {
  const SignInWithBiometrics(
    this._signIn,
    this._vault,
    this._authenticator,
    this._preferences,
  );

  final SignIn _signIn;
  final CredentialVault _vault;
  final BiometricAuthenticator _authenticator;
  final PreferencesRepository _preferences;

  Future<BiometricKind?> availableKind() async {
    final enabled =
        await _preferences.biometricPreference() == BiometricPreference.enabled;

    return enabled && await _vault.readLogin() != null
        ? _authenticator.availableKind()
        : null;
  }

  Future<Session?> execute() async {
    if (!await _authenticator.authenticate()) {
      return null;
    }

    final login = await _vault.readLogin();

    if (login == null) {
      return null;
    }

    try {
      return await _signIn.executeOnStation(
        login.identifier,
        Password.create(login.password),
      );
    } on InvalidCredentials {
      await _vault.deleteLogin();

      rethrow;
    }
  }
}
