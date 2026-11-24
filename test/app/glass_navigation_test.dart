import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every tab bar and every navigation bar of the app is drawn with '
      'Liquid Glass (HT03, criteria 1 and 5)', () {
    final cupertinoBars = RegExp(
      r'\b(CupertinoTabScaffold|CupertinoTabBar|CupertinoNavigationBar|'
      r'CupertinoSliverNavigationBar)\(',
    );
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => cupertinoBars.hasMatch(file.readAsStringSync()))
        .map((file) => file.path);

    expect(files, isEmpty);
  });
}
