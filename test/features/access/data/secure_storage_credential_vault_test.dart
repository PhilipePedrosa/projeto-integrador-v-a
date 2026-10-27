import 'package:conecta/features/access/data/secure_storage_credential_vault.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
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

  group('login for the biometrics (RNF14)', () {
    const login = StoredLogin(identifier: '52998224725', password: '482915');

    test('has no login at first', () async {
      expect(await vault.readLogin(), isNull);
    });

    test('keeps the login in the Keychain or the Keystore', () async {
      await vault.saveLogin(login);

      final stored = await vault.readLogin();

      expect(stored?.identifier, '52998224725');
      expect(stored?.password, '482915');
      expect(await const FlutterSecureStorage().read(key: 'login'), isNotNull);
    });

    test('deletes only the login', () async {
      await vault.saveDeviceCredential('credential');
      await vault.saveLogin(login);

      await vault.deleteLogin();

      expect(await vault.readLogin(), isNull);
      expect(await vault.readDeviceCredential(), 'credential');
    });
  });
}
