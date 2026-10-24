abstract interface class CredentialVault {
  Future<void> saveDeviceCredential(String credential);

  Future<String?> readDeviceCredential();

  Future<void> deleteDeviceCredential();
}
