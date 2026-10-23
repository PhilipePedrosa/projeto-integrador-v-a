import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/local_cache.dart';

class SignOut {
  const SignOut(this._repository, this._vault, this._cache);

  final AuthRepository _repository;
  final CredentialVault _vault;
  final LocalCache _cache;

  Future<void> execute() async {
    await _repository.signOut();
    await _vault.deleteDeviceCredential();
    await _cache.clear();
  }
}
