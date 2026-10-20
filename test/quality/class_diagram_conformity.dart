import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

typedef _Association = ({String type, String? role});

final _classPattern = RegExp(
  r'^\s*(?:abstract\s+)?class\s+(\w+)(?:\s+<<[^>]+>>)?[ \t]*(\{([^}]*)\})?',
  multiLine: true,
);
final _enumPattern = RegExp(
  r'^\s*enum\s+(\w+)(?:\s+<<[^>]+>>)?[ \t]*\{([^}]*)\}',
  multiLine: true,
);
final _attributePattern = RegExp(
  r'^\s*\+\s*(\w+)\s*:\s*([^(){}]+?)\s*$',
  multiLine: true,
);
final _associationPattern = RegExp(
  r'^\s*(\w+)\s*(?:"[^"]*")?\s*(?:\*--|o--|-->)\s*(?:"([^"]*)")?\s*(\w+)'
  r'\s*(?::\s*(\w+))?\s*$',
  multiLine: true,
);
final _valuePattern = RegExp(r'^\s*(\w+)\s*$', multiLine: true);

class ClassDiagramModel {
  ClassDiagramModel._();

  factory ClassDiagramModel.parse(Iterable<String> diagrams) {
    final model = ClassDiagramModel._();

    diagrams.forEach(model._read);

    return model;
  }

  factory ClassDiagramModel.load(Directory directory) {
    final diagrams = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.puml'))
        .map((file) => file.readAsStringSync());

    return ClassDiagramModel.parse(diagrams);
  }

  final _names = <String>{};
  final _attributes = <String, Map<String, String>>{};
  final _values = <String, List<String>>{};
  final _associations = <String, List<_Association>>{};

  Map<String, String>? attributesOf(String className) => _attributes[className];

  List<String>? valuesOf(String enumName) => _values[enumName];

  List<String> differences(String source, {String file = ''}) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;

    return [
      for (final declaration in unit.declarations)
        ...switch (declaration) {
          ClassDeclaration() => _classDifferences(declaration),
          EnumDeclaration() => _enumDifferences(declaration),
          _ => const <String>[],
        },
    ].map((difference) => '$file: $difference').toList();
  }

  List<String> differencesInDirectory(Directory directory) {
    if (!directory.existsSync()) {
      return [];
    }

    final files = directory
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => !file.path.endsWith('.g.dart'));

    return [
      for (final file in files)
        ...differences(
          file.readAsStringSync(),
          file: file.path.replaceAll(r'\', '/'),
        ),
    ];
  }

  void _read(String diagram) {
    for (final match in _classPattern.allMatches(diagram)) {
      final name = match.group(1)!;
      final body = match.group(3);

      _names.add(name);
      if (body != null) {
        _attributes.putIfAbsent(name, () => {}).addAll({
          for (final attribute in _attributePattern.allMatches(body))
            attribute.group(1)!: attribute.group(2)!,
        });
      }
    }

    for (final match in _enumPattern.allMatches(diagram)) {
      _names.add(match.group(1)!);
      _values[match.group(1)!] = [
        for (final value in _valuePattern.allMatches(match.group(2)!))
          value.group(1)!,
      ];
    }

    for (final match in _associationPattern.allMatches(diagram)) {
      final target = match.group(3)!;

      _associations.putIfAbsent(match.group(1)!, () => []).add((
        type: _associationType(target, match.group(2) ?? '1'),
        role: match.group(4),
      ));
    }
  }

  static String _associationType(String target, String multiplicity) {
    final upper = multiplicity.split('..').last;

    if (upper == '*' || (int.tryParse(upper) ?? 1) > 1) {
      return 'List<$target>';
    }

    return multiplicity.startsWith('0') ? '$target?' : target;
  }

  List<String> _classDifferences(ClassDeclaration declaration) {
    final name = declaration.namePart.typeName.lexeme;

    if (name.startsWith('_')) {
      return [];
    }

    if (!_names.contains(name)) {
      return ['$name is not in the class diagrams'];
    }

    final fields = _fieldsOf(declaration);
    final expected = _attributes[name] ?? const {};
    final associations = _associations[name] ?? const [];

    return [
      for (final MapEntry(key: attribute, value: type) in expected.entries)
        if (!fields.containsKey(attribute))
          '$name.$attribute is missing'
        else if (fields[attribute] != type)
          '$name.$attribute is ${fields[attribute]}, expected $type',
      for (final MapEntry(key: field, value: type) in fields.entries)
        if (!expected.containsKey(field) &&
            !associations.any(
              (association) =>
                  association.type == type &&
                  (association.role ?? field) == field,
            ))
          '$name.$field is not in the class diagram',
    ];
  }

  List<String> _enumDifferences(EnumDeclaration declaration) {
    final name = declaration.namePart.typeName.lexeme;

    if (!_names.contains(name)) {
      return ['$name is not in the class diagrams'];
    }

    final values = [
      for (final constant in declaration.body.constants) constant.name.lexeme,
    ];
    final expected = _values[name] ?? const [];

    return [
      for (final value in expected)
        if (!values.contains(value)) '$name.$value is missing',
      for (final value in values)
        if (!expected.contains(value))
          '$name.$value is not in the class diagram',
    ];
  }

  static Map<String, String> _fieldsOf(ClassDeclaration declaration) {
    final body = declaration.body;

    if (body is! BlockClassBody) {
      return {};
    }

    return {
      for (final member in body.members.whereType<FieldDeclaration>())
        if (!member.isStatic)
          for (final variable in member.fields.variables)
            variable.name.lexeme: member.fields.type?.toSource() ?? 'dynamic',
    };
  }
}
