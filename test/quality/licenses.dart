import 'dart:convert';
import 'dart:io';

const _allowed = {
  'MIT': 'permission is hereby granted, free of charge',
  'BSD': 'redistribution and use in source and binary forms',
  'Apache-2.0': 'apache license',
};
const _copyleft = [
  'gnu general public license',
  'gnu lesser general public license',
  'gnu affero general public license',
  'mozilla public license',
  'eclipse public license',
  'server side public license',
];
// dbus and bluez serve only the Linux builds of the notifications and the
// Bluetooth.
const licenseExceptions = {'dbus', 'bluez'};
const _licenseFiles = [
  'LICENSE',
  'LICENSE.md',
  'LICENSE.txt',
  'LICENCE',
  'COPYING',
];

final _lockedPackage = RegExp(r'^  (\S+):\n((?:    .*\n?)+)', multiLine: true);
final _source = RegExp(r'^    source: (\S+)', multiLine: true);
final _version = RegExp(r'^    version: "([^"]+)"', multiLine: true);

String? classifyLicense(String text) {
  final lowerText = text.toLowerCase();

  if (_copyleft.any(lowerText.contains)) {
    return null;
  }

  for (final MapEntry(key: license, value: marker) in _allowed.entries) {
    if (lowerText.contains(marker)) {
      return license;
    }
  }

  return null;
}

List<String> licenseViolations(
  String lockfile,
  Map<String, Directory> directories, {
  Set<String> exceptions = const {},
}) {
  return [
    for (final match in _lockedPackage.allMatches(lockfile))
      if (_source.firstMatch(match.group(2)!)?.group(1) != 'sdk' &&
          !exceptions.contains(match.group(1)))
        ?_violation(
          '${match.group(1)} ${_version.firstMatch(match.group(2)!)?.group(1)}',
          directories[match.group(1)],
        ),
  ];
}

String? _violation(String package, Directory? directory) {
  final file = directory == null
      ? null
      : _licenseFiles
            .map((name) => File('${directory.path}/$name'))
            .where((file) => file.existsSync())
            .firstOrNull;

  if (file == null) {
    return '$package has no license file';
  }

  final isAllowed = classifyLicense(file.readAsStringSync()) != null;

  return isAllowed ? null : '$package has no MIT, BSD or Apache 2.0 license';
}

Map<String, Directory> packageDirectories(File packageConfig) {
  final config =
      jsonDecode(packageConfig.readAsStringSync()) as Map<String, Object?>;
  final packages = (config['packages']! as List<Object?>)
      .cast<Map<String, Object?>>();

  return {
    for (final package in packages)
      package['name']! as String: Directory.fromUri(
        packageConfig.uri.resolve(package['rootUri']! as String),
      ),
  };
}
