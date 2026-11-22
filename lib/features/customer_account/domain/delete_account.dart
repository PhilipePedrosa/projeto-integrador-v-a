import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/local_cache.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';

class DeleteAccount {
  const DeleteAccount(this._repository, this._vault, this._cache);

  final CustomerRepository _repository;
  final CredentialVault _vault;
  final LocalCache _cache;

  Future<void> execute() async {
    await _repository.deleteAccount();
    await _vault.deleteLogin();
    await _vault.deleteDeviceCredential();
    await _cache.clear();
  }
}
