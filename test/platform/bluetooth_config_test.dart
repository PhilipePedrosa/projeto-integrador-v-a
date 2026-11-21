import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String normalized(String path) {
  return File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
}

void main() {
  test('iOS explains the use of the Bluetooth in the redemption (RF34)', () {
    expect(
      normalized('ios/Runner/Info.plist'),
      contains(
        '<key>NSBluetoothAlwaysUsageDescription</key> '
        '<string>O Conecta usa o Bluetooth para encontrar os aparelhos por '
        'perto no resgate de pontos.</string>',
      ),
    );
  });

  test('Android declares the permissions of nearby devices, without the '
      'location (RF34)', () {
    final manifest = normalized('android/app/src/main/AndroidManifest.xml');

    expect(
      manifest,
      contains(
        '<uses-permission android:name="android.permission.BLUETOOTH_SCAN" '
        'android:usesPermissionFlags="neverForLocation" />',
      ),
    );
    expect(
      manifest,
      contains(
        '<uses-permission '
        'android:name="android.permission.BLUETOOTH_ADVERTISE" />',
      ),
    );
    expect(
      manifest,
      contains(
        '<uses-permission '
        'android:name="android.permission.BLUETOOTH_CONNECT" />',
      ),
    );
  });
}
