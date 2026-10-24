import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageCredentialVault implements CredentialVault {
  const SecureStorageCredentialVault(this._storage);

  static const _deviceCredentialKey = 'device_credential';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveDeviceCredential(String credential) {
    return _storage.write(key: _deviceCredentialKey, value: credential);
  }

  @override
  Future<String?> readDeviceCredential() {
    return _storage.read(key: _deviceCredentialKey);
  }

  @override
  Future<void> deleteDeviceCredential() {
    return _storage.delete(key: _deviceCredentialKey);
  }
}
