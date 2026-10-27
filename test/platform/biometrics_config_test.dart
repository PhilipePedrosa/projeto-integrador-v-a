import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String normalized(String path) {
  return File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
}

void main() {
  test('iOS explains the use of the Face ID (RF06)', () {
    expect(
      normalized('ios/Runner/Info.plist'),
      contains(
        '<key>NSFaceIDUsageDescription</key> '
        '<string>O Conecta usa o Face ID para você entrar sem digitar a '
        'senha.</string>',
      ),
    );
  });

  test('Android runs the app in a fragment activity, which the biometric '
      'prompt requires (RF06)', () {
    expect(
      normalized(
        'android/app/src/main/kotlin/br/com/hotpetro/conecta/MainActivity.kt',
      ),
      contains('class MainActivity : FlutterFragmentActivity()'),
    );
  });
}
