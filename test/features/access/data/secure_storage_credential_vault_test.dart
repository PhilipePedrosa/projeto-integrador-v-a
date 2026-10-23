import 'package:conecta/features/access/data/secure_storage_credential_vault.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late SecureStorageCredentialVault vault;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    vault = const SecureStorageCredentialVault(FlutterSecureStorage());
  });

  test('has no device credential at first', () async {
    expect(await vault.readDeviceCredential(), isNull);
  });

  test('keeps the device credential in the Keychain or the Keystore '
      '(RN19B)', () async {
    await vault.saveDeviceCredential('credential');

    expect(await vault.readDeviceCredential(), 'credential');
    expect(
      await const FlutterSecureStorage().read(key: 'device_credential'),
      'credential',
    );
  });

  test('deletes the device credential', () async {
    await vault.saveDeviceCredential('credential');

    await vault.deleteDeviceCredential();

    expect(await vault.readDeviceCredential(), isNull);
  });
}
