import 'dart:io';

const _appPackage = 'package:conecta/';
const _domainForbiddenPackages = ['package:supabase_flutter/'];
const _layers = {'presentation', 'domain', 'data'};

class Violation {
  const Violation(this.file, this.import, this.rule);

  final String file;
  final String import;
  final int rule;

  @override
  String toString() => '$file imports $import, breaking rule $rule';
}

class _Location {
  const _Location({required this.area, this.feature, this.layer});

  factory _Location.of(String libPath) {
    final parts = libPath.split('/');
    final area = parts.length > 1 ? parts[1] : '';

    if (area == 'features' && parts.length > 3) {
      return _Location(area: area, feature: parts[2], layer: _layer(parts[3]));
    }

    if (area == 'core' && parts.length > 2) {
      return _Location(area: area, layer: _layer(parts[2]));
    }

    return _Location(area: area);
  }

  static String? _layer(String folder) =>
      _layers.contains(folder) ? folder : null;

  final String area;
  final String? feature;
  final String? layer;
}

class _Import {
  _Import(String file, this.uri)
    : source = _Location.of(file),
      target = _targetPath(file, uri) == null
          ? null
          : _Location.of(_targetPath(file, uri)!);

  final String uri;
  final _Location source;
  final _Location? target;

  static String? _targetPath(String file, String uri) {
    if (uri.startsWith(_appPackage)) {
      return 'lib/${uri.substring(_appPackage.length)}';
    }

    if (uri.contains(':')) {
      return null;
    }

    return Uri.parse(file).resolve(uri).path;
  }
}

final _rules = <int, bool Function(_Import)>{
  1: _domainImportsOuterLayer,
  2: _presentationImportsData,
  3: _featureImportsAnotherFeatureOuterLayer,
  4: _coreImportsFeaturesOrApp,
  5: _appImportsData,
};

bool _domainImportsOuterLayer(_Import import) {
  if (import.source.layer != 'domain') {
    return false;
  }

  final targetLayer = import.target?.layer;

  return targetLayer == 'data' ||
      targetLayer == 'presentation' ||
      _domainForbiddenPackages.any(import.uri.startsWith);
}

bool _presentationImportsData(_Import import) =>
    import.source.layer == 'presentation' && import.target?.layer == 'data';

bool _featureImportsAnotherFeatureOuterLayer(_Import import) {
  final sourceFeature = import.source.feature;
  final targetFeature = import.target?.feature;

  return sourceFeature != null &&
      targetFeature != null &&
      sourceFeature != targetFeature &&
      import.target?.layer != 'domain';
}

bool _coreImportsFeaturesOrApp(_Import import) =>
    import.source.area == 'core' &&
    const {'features', 'app', 'main.dart'}.contains(import.target?.area);

bool _appImportsData(_Import import) =>
    import.source.area == 'app' && import.target?.layer == 'data';

List<Violation> checkImports(Map<String, List<String>> importsByFile) {
  return [
    for (final MapEntry(key: file, value: uris) in importsByFile.entries)
      for (final uri in uris)
        for (final MapEntry(key: rule, value: isBroken) in _rules.entries)
          if (isBroken(_Import(file, uri))) Violation(file, uri, rule),
  ];
}

final _directive = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');

List<Violation> checkDirectory(Directory directory) {
  final files = directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));

  return checkImports({
    for (final file in files)
      file.path.replaceAll(r'\', '/'): [
        for (final line in file.readAsLinesSync())
          ?_directive.firstMatch(line)?.group(1),
      ],
  });
}
