import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String normalized(String path) {
  return File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
}

void main() {
  test('shows Conecta HP under the icon on iOS (RNF05)', () {
    expect(
      normalized('ios/Runner/Info.plist'),
      contains('<key>CFBundleDisplayName</key> <string>Conecta HP</string>'),
    );
  });

  test('shows Conecta HP under the icon on Android (RNF05)', () {
    expect(
      normalized('android/app/src/main/AndroidManifest.xml'),
      contains('android:label="Conecta HP"'),
    );
  });
}
