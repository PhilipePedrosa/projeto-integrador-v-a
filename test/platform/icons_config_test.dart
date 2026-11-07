import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the app bundles the font of the iOS icons, such as the back '
      'button', () async {
    final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json'),
    ) as List<Object?>;
    final families = manifest
        .map((entry) => (entry! as Map<String, Object?>)['family'])
        .toList();

    expect(
      families,
      contains(
        'packages/${CupertinoIcons.iconFontPackage}/'
        '${CupertinoIcons.iconFont}',
      ),
    );
  });
}
