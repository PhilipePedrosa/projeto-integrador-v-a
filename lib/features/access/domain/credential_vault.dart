import 'package:conecta/features/access/domain/stored_login.dart';

abstract interface class CredentialVault {
  Future<void> saveDeviceCredential(String credential);

  Future<String?> readDeviceCredential();

  Future<void> deleteDeviceCredential();

  Future<void> saveLogin(StoredLogin login);

  Future<StoredLogin?> readLogin();

  Future<void> deleteLogin();
}
