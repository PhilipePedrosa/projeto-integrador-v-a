@Tags(['quality', 'complexity'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'cyclomatic_complexity.dart';

void main() {
  int complexityOf(String source) => measure(source).single.complexity;

  group('counting', () {
    test('a function without decisions has complexity 1', () {
      expect(complexityOf('int answer() => 42;'), 1);
    });

    test('each if and else if adds 1', () {
      expect(
        complexityOf('''
          String size(int value) {
            if (value < 10) {
              return 'small';
            } else if (value < 100) {
              return 'medium';
            }
            return 'large';
          }
        '''),
        3,
      );
    });

    test('loops, catch, conditional and logical operators add 1 each', () {
      expect(
        complexityOf('''
          void process(List<int> values, int? limit) {
            for (var i = 0; i < values.length; i++) {}
            for (final value in values) {}
            while (values.isEmpty) {}
            do {} while (values.isEmpty);
            try {} catch (error) {}
            final label = values.isEmpty ? 'empty' : 'full';
            final ready = values.isNotEmpty && label != '' || limit == null;
            final max = limit ?? 0;
          }
        '''),
        10,
      );
    });

    test('collection if and for add 1 each', () {
      expect(
        complexityOf('''
          List<int> evens(List<int> values) => [
            for (final value in values)
              if (value.isEven) value,
          ];
        '''),
        3,
      );
    });

    test('each switch case adds 1, and the default case does not', () {
      expect(
        complexityOf('''
          String name(int day) {
            switch (day) {
              case 1:
                return 'Monday';
              case 2:
                return 'Tuesday';
              default:
                return 'Other';
            }
          }
        '''),
        3,
      );
    });

    test('each switch expression case adds 1, and the wildcard does not', () {
      expect(
        complexityOf('''
          String name(int day) => switch (day) {
            1 => 'Monday',
            2 => 'Tuesday',
            _ => 'Other',
          };
        '''),
        3,
      );
    });
  });

  group('naming', () {
    test('names top-level functions, methods and constructors', () {
      final names = measure('''
        void start() {}
        class Wallet {
          Wallet();
          Wallet.empty();
          int balance() => 0;
        }
      ''').map((function) => function.name);

      expect(names, ['start', 'Wallet.new', 'Wallet.empty', 'Wallet.balance']);
    });
  });

  group('limit', () {
    const branches = '''
      if (a) {} if (a) {} if (a) {} if (a) {} if (a) {}
      if (a) {} if (a) {} if (a) {} if (a) {}
    ''';

    test('accepts a function with complexity 10', () {
      expect(exceeding(10, 'void allowed(bool a) { $branches }'), isEmpty);
    });

    test('reports a function with complexity 11, with its file and name', () {
      final report = exceeding(
        10,
        'void tooComplex(bool a) { $branches if (a) {} }',
        file: 'lib/sample.dart',
      ).single;

      expect(
        report.toString(),
        'lib/sample.dart: tooComplex has cyclomatic complexity 11 (limit 10)',
      );
    });
  });

  test('no function in lib has cyclomatic complexity above 10', () {
    expect(exceedingInDirectory(10, Directory('lib')), isEmpty);
  });
}
