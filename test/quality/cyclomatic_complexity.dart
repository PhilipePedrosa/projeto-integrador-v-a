import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';

class FunctionComplexity {
  const FunctionComplexity(this.file, this.name, this.complexity);

  final String file;
  final String name;
  final int complexity;
}

class ComplexityViolation {
  const ComplexityViolation(this.function, this.limit);

  final FunctionComplexity function;
  final int limit;

  @override
  String toString() =>
      '${function.file}: ${function.name} has cyclomatic complexity '
      '${function.complexity} (limit $limit)';
}

List<FunctionComplexity> measure(String source, {String file = ''}) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final collector = _FunctionCollector(file);

  unit.accept(collector);

  return collector.functions;
}

List<ComplexityViolation> exceeding(
  int limit,
  String source, {
  String file = '',
}) {
  return [
    for (final function in measure(source, file: file))
      if (function.complexity > limit) ComplexityViolation(function, limit),
  ];
}

List<ComplexityViolation> exceedingInDirectory(int limit, Directory directory) {
  final files = directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => !file.path.endsWith('.g.dart'));

  return [
    for (final file in files)
      ...exceeding(
        limit,
        file.readAsStringSync(),
        file: file.path.replaceAll(r'\', '/'),
      ),
  ];
}

class _FunctionCollector extends RecursiveAstVisitor<void> {
  _FunctionCollector(this.file);

  final String file;
  final functions = <FunctionComplexity>[];
  String? _typeName;

  @override
  void visitClassDeclaration(ClassDeclaration node) =>
      _insideType(node.namePart.typeName.lexeme, node);

  @override
  void visitEnumDeclaration(EnumDeclaration node) =>
      _insideType(node.namePart.typeName.lexeme, node);

  @override
  void visitMixinDeclaration(MixinDeclaration node) =>
      _insideType(node.name.lexeme, node);

  @override
  void visitExtensionDeclaration(ExtensionDeclaration node) =>
      _insideType(node.name?.lexeme ?? 'extension', node);

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) =>
      _add(node.name.lexeme, node);

  @override
  void visitMethodDeclaration(MethodDeclaration node) =>
      _add('$_typeName.${node.name.lexeme}', node);

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) =>
      _add('$_typeName.${node.name?.lexeme ?? 'new'}', node);

  void _insideType(String name, AstNode node) {
    _typeName = name;
    node.visitChildren(this);
    _typeName = null;
  }

  void _add(String name, AstNode node) {
    final counter = _DecisionCounter();
    node.visitChildren(counter);
    functions.add(FunctionComplexity(file, name, 1 + counter.decisions));
  }
}

class _DecisionCounter extends RecursiveAstVisitor<void> {
  static const _logicalOperators = {
    TokenType.AMPERSAND_AMPERSAND,
    TokenType.BAR_BAR,
    TokenType.QUESTION_QUESTION,
  };

  var decisions = 0;

  void _count(AstNode node) {
    decisions++;
    node.visitChildren(this);
  }

  @override
  void visitIfStatement(IfStatement node) => _count(node);

  @override
  void visitIfElement(IfElement node) => _count(node);

  @override
  void visitForStatement(ForStatement node) => _count(node);

  @override
  void visitForElement(ForElement node) => _count(node);

  @override
  void visitWhileStatement(WhileStatement node) => _count(node);

  @override
  void visitDoStatement(DoStatement node) => _count(node);

  @override
  void visitCatchClause(CatchClause node) => _count(node);

  @override
  void visitConditionalExpression(ConditionalExpression node) => _count(node);

  @override
  void visitSwitchCase(SwitchCase node) => _count(node);

  @override
  void visitSwitchPatternCase(SwitchPatternCase node) => _count(node);

  @override
  void visitSwitchExpressionCase(SwitchExpressionCase node) {
    if (node.guardedPattern.pattern is WildcardPattern) {
      node.visitChildren(this);
    } else {
      _count(node);
    }
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (_logicalOperators.contains(node.operator.type)) {
      _count(node);
    } else {
      node.visitChildren(this);
    }
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (node.operator.type == TokenType.QUESTION_QUESTION_EQ) {
      _count(node);
    } else {
      node.visitChildren(this);
    }
  }
}
