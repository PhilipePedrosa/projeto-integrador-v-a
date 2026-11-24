import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('installs on iOS 26 or later in every build configuration (RNF01)', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();
    final targets = RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);')
        .allMatches(project)
        .map((match) => match.group(1))
        .toList();

    expect(targets, ['26.0', '26.0', '26.0']);
  });
}
