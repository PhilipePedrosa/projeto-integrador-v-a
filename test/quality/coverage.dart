import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

typedef LineHits = Map<int, int>;

final _sourceFile = RegExp(r'^SF:(.+)$');
final _lineData = RegExp(r'^DA:(\d+),(\d+)');

Map<String, LineHits> parseLcov(String lcov) {
  final coverage = <String, LineHits>{};
  LineHits? current;

  for (final line in lcov.split('\n')) {
    final source = _sourceFile.firstMatch(line);
    final data = _lineData.firstMatch(line);

    if (source != null) {
      current = coverage[source.group(1)!.replaceAll(r'\', '/')] = {};
    } else if (data != null) {
      current?[int.parse(data.group(1)!)] = int.parse(data.group(2)!);
    }
  }

  return coverage;
}

Set<int> ignoredLines(String source) {
  final lines = source.split('\n');
  final ignored = <int>{};
  var ignoring = false;

  if (source.contains('// coverage:ignore-file')) {
    return {for (var number = 1; number <= lines.length; number++) number};
  }

  for (final (index, line) in lines.indexed) {
    if (line.contains('// coverage:ignore-start')) {
      ignoring = true;
    }

    if (ignoring || line.contains('// coverage:ignore-line')) {
      ignored.add(index + 1);
    }

    if (line.contains('// coverage:ignore-end')) {
      ignoring = false;
    }
  }

  return ignored..addAll(_constConstructorLines(source));
}

bool hasExecutableCode(String source) {
  final finder = _ExecutableCodeFinder();

  parseString(content: source, throwIfDiagnostics: false).unit.accept(finder);

  return finder.found;
}

Set<int> _constConstructorLines(String source) {
  final result = parseString(content: source, throwIfDiagnostics: false);
  final constructors = <ConstructorDeclaration>[];

  result.unit.accept(_ConstConstructorFinder(constructors));

  return {
    for (final constructor in constructors)
      for (
        var line = result.lineInfo.getLocation(constructor.offset).lineNumber;
        line <= result.lineInfo.getLocation(constructor.end).lineNumber;
        line++
      )
        line,
  };
}

String? layerOf(String file) {
  final parts = file.split('/');
  final layerIndex = switch (parts) {
    ['lib', 'core', _, ...] => 2,
    ['lib', 'features', _, _, ...] => 3,
    _ => -1,
  };

  return layerIndex < 0 || file.endsWith('.g.dart') ? null : parts[layerIndex];
}

List<String> coverageViolations({
  required Map<String, LineHits> coverage,
  required Map<String, String> sources,
  required Map<String, int> minimums,
}) {
  return [
    for (final MapEntry(key: layer, value: minimum) in minimums.entries)
      ..._layerViolations(layer, minimum, coverage, sources),
  ];
}

List<String> _layerViolations(
  String layer,
  int minimum,
  Map<String, LineHits> coverage,
  Map<String, String> sources,
) {
  final files = sources.keys.where((file) => layerOf(file) == layer).toList();
  final hits = [
    for (final file in files)
      if (coverage[file] case final lines?)
        for (final MapEntry(key: line, value: count) in lines.entries)
          if (!ignoredLines(sources[file]!).contains(line)) count,
  ];
  final hitCount = hits.where((count) => count > 0).length;
  final percent = hits.isEmpty ? 100.0 : hitCount * 100 / hits.length;

  return [
    for (final file in files)
      if (!coverage.containsKey(file) && hasExecutableCode(sources[file]!))
        '$file has no coverage',
    if (percent < minimum)
      '$layer coverage is ${percent.toStringAsFixed(1)}%, minimum $minimum%',
  ];
}

class _ExecutableCodeFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) => found = true;

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {
    found = true;
  }

  @override
  void visitConstructorFieldInitializer(ConstructorFieldInitializer node) {
    found = true;
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    found = found || node.initializer != null;
  }
}

class _ConstConstructorFinder extends RecursiveAstVisitor<void> {
  _ConstConstructorFinder(this.constructors);

  final List<ConstructorDeclaration> constructors;

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    if (node.constKeyword != null) {
      constructors.add(node);
    }
  }
}
