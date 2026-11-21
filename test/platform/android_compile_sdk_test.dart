import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const appCompileSdk = 36;

final _compileSdk = RegExp(r'compileSdk(?:Version)?\s*=?\s*(\d+)');

void main() {
  test('every Android plugin compiles with the SDK of the app, which the '
      'Android Gradle plugin in use supports', () {
    final config = jsonDecode(
      File('.dart_tool/package_config.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final packages = (config['packages']! as List<Object?>)
        .cast<Map<String, Object?>>();
    final newer = <String>[];

    for (final package in packages) {
      final root = Directory.fromUri(
        File('.dart_tool/package_config.json').absolute.uri
            .resolve(package['rootUri']! as String),
      );

      for (final name in ['build.gradle', 'build.gradle.kts']) {
        final gradle = File('${root.path}/android/$name');
        final match = gradle.existsSync()
            ? _compileSdk.firstMatch(gradle.readAsStringSync())
            : null;

        if (match != null && int.parse(match.group(1)!) > appCompileSdk) {
          newer.add('${package['name']} compiles with ${match.group(1)}');
        }
      }
    }

    expect(newer, isEmpty);
  });
}
