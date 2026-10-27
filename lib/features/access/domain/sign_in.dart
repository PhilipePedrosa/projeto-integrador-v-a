import 'package:conecta/core/domain/document.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';

class SignIn {
  const SignIn(this._repository, this._verifier, this._vault);

  static final _systemPassword = RegExp(r'^\d{12}$');

  final AuthRepository _repository;
  final StationNetworkVerifier _verifier;
  final CredentialVault _vault;

  Future<Session> execute(Document identifier, Password password) async {
    final outcome = await _repository.signIn(identifier.value, password.value);

    return outcome.session;
  }

  Future<Session> executeOnStation(String identifier, Password password) async {
    try {
      final outcome = await _repository.signIn(
        identifier,
        password.value,
        proof: await _verifier.getProof(),
        deviceCredential: await _vault.readDeviceCredential(),
      );

      if (outcome.deviceCredential case final credential?) {
        await _vault.saveDeviceCredential(credential);
      }

      return outcome.session;
    } on OutsideStationNetwork {
      await _vault.deleteDeviceCredential();

      rethrow;
    }
  }

  Future<Session> executeAsSystem(String password) async {
    if (!_systemPassword.hasMatch(password)) {
      throw const FormatException('The system password has 12 digits.');
    }

    final outcome = await _repository.signIn(
      '',
      password,
      proof: await _verifier.getProof(),
    );

    return outcome.session;
  }
}
