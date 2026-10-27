import 'dart:convert';

import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageCredentialVault implements CredentialVault {
  const SecureStorageCredentialVault(this._storage);

  static const _deviceCredentialKey = 'device_credential';
  static const _loginKey = 'login';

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

  @override
  Future<void> saveLogin(StoredLogin login) {
    return _storage.write(
      key: _loginKey,
      value: jsonEncode({
        'identifier': login.identifier,
        'password': login.password,
      }),
    );
  }

  @override
  Future<StoredLogin?> readLogin() async {
    final stored = await _storage.read(key: _loginKey);

    if (stored == null) {
      return null;
    }

    final login = jsonDecode(stored) as Map<String, Object?>;

    return StoredLogin(
      identifier: login['identifier']! as String,
      password: login['password']! as String,
    );
  }

  @override
  Future<void> deleteLogin() => _storage.delete(key: _loginKey);
}
