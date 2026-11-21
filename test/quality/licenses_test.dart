@Tags(['quality', 'licenses'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'licenses.dart';

const mitText = '''
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software")...
''';
const bsdText = '''
Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met...
''';
const apacheText = '''
                                 Apache License
                           Version 2.0, January 2004
''';
const gplText = '''
                    GNU GENERAL PUBLIC LICENSE
                       Version 3, 29 June 2007
''';

void main() {
  group('classification', () {
    test('recognizes the MIT, BSD and Apache 2.0 licenses', () {
      expect(classifyLicense(mitText), 'MIT');
      expect(classifyLicense(bsdText), 'BSD');
      expect(classifyLicense(apacheText), 'Apache-2.0');
    });

    test('rejects a copyleft license', () {
      expect(classifyLicense(gplText), isNull);
    });

    test('rejects a permissive text that also carries a copyleft license', () {
      expect(classifyLicense('$mitText\n$gplText'), isNull);
    });
  });

  group('dependencies', () {
    late Directory packages;

    setUp(() => packages = Directory.systemTemp.createTempSync('licenses'));
    tearDown(() => packages.deleteSync(recursive: true));

    Directory package(String name, String? license) {
      final directory = Directory('${packages.path}/$name')..createSync();

      if (license != null) {
        File('${directory.path}/LICENSE').writeAsStringSync(license);
      }

      return directory;
    }

    const lockfile = '''
packages:
  allowed:
    dependency: transitive
    description:
      name: allowed
    source: hosted
    version: "1.0.0"
  copyleft:
    dependency: "direct main"
    description:
      name: copyleft
    source: hosted
    version: "2.1.0"
  unlicensed:
    dependency: "direct dev"
    description:
      name: unlicensed
    source: hosted
    version: "0.3.0"
  flutter:
    dependency: "direct main"
    description: flutter
    source: sdk
    version: "0.0.0"
''';

    test('reports packages without an allowed license and ignores the SDK', () {
      final violations = licenseViolations(lockfile, {
        'allowed': package('allowed', mitText),
        'copyleft': package('copyleft', gplText),
        'unlicensed': package('unlicensed', null),
      });

      expect(violations, [
        'copyleft 2.1.0 has no MIT, BSD or Apache 2.0 license',
        'unlicensed 0.3.0 has no license file',
      ]);
    });

    test('accepts only the packages listed as exceptions', () {
      final violations = licenseViolations(
        lockfile,
        {
          'allowed': package('allowed', mitText),
          'copyleft': package('copyleft', gplText),
          'unlicensed': package('unlicensed', null),
        },
        exceptions: {'copyleft'},
      );

      expect(violations, ['unlicensed 0.3.0 has no license file']);
    });
  });

  test('dbus and bluez are the only exceptions, because only the Linux build '
      'uses them', () {
    expect(licenseExceptions, {'dbus', 'bluez'});
  });

  test('every dependency of the project has an allowed license', () {
    final violations = licenseViolations(
      File('pubspec.lock').readAsStringSync(),
      packageDirectories(File('.dart_tool/package_config.json')),
      exceptions: licenseExceptions,
    );

    expect(violations, isEmpty);
  });
}
