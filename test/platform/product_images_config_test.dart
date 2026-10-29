import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('iOS explains the use of the photo library (RF21)', () {
    expect(
      File('ios/Runner/Info.plist')
          .readAsStringSync()
          .replaceAll(RegExp(r'\s+'), ' '),
      contains(
        '<key>NSPhotoLibraryUsageDescription</key> '
        '<string>O Conecta usa as suas fotos para a imagem dos produtos da '
        'loja.</string>',
      ),
    );
  });
}
