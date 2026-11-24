import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<int> lockedVersion(String package) {
  final lock = File('pubspec.lock').readAsStringSync();
  final version = RegExp(
    '\n  $package:\n(?:    .*\n)*?    version: "([0-9.]+)"',
  ).firstMatch(lock)!.group(1)!;

  return version.split('.').map(int.parse).toList();
}

bool atLeast(List<int> version, List<int> minimum) {
  for (var index = 0; index < minimum.length; index++) {
    if (version[index] != minimum[index]) {
      return version[index] > minimum[index];
    }
  }

  return true;
}

void main() {
  test('uses a shared_preferences_android whose classes survive the R8 of '
      'the release build (RNF01)', () {
    expect(
      atLeast(lockedVersion('shared_preferences_android'), [2, 5, 2]),
      isTrue,
    );
  });
}
