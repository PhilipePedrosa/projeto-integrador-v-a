@Tags(['quality', 'coverage'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'coverage.dart';

void main() {
  const lcov = '''
SF:lib/core/domain/wallet.dart
DA:1,1
DA:2,1
DA:3,0
DA:4,1
end_of_record
SF:lib/features/wallet/data/cached_wallet_repository.dart
DA:1,1
DA:2,1
end_of_record
SF:lib/core/data/local/local_database.g.dart
DA:1,0
end_of_record
''';

  final coverage = parseLcov(lcov);

  group('reading', () {
    test('finds whether a source has executable code', () {
      expect(hasExecutableCode('int sum(int a, int b) => a + b;'), isTrue);
      expect(hasExecutableCode('void log() {}'), isTrue);
      expect(hasExecutableCode('final limit = 10;'), isTrue);
      expect(
        hasExecutableCode('class A { A() : b = 1; final int b; }'),
        isTrue,
      );
      expect(hasExecutableCode('enum Role { admin }'), isFalse);
      expect(
        hasExecutableCode('abstract interface class R { void save(); }'),
        isFalse,
      );
    });

    test('reads the hits of each line of each file', () {
      expect(coverage['lib/core/domain/wallet.dart'], {1: 1, 2: 1, 3: 0, 4: 1});
    });

    test(
      'finds the layer of core and feature files and skips generated ones',
      () {
        expect(layerOf('lib/core/domain/wallet.dart'), 'domain');
        expect(layerOf('lib/features/wallet/data/wallet_model.dart'), 'data');
        expect(layerOf('lib/core/data/local/local_database.g.dart'), isNull);
        expect(layerOf('lib/app/conecta_app.dart'), isNull);
      },
    );

    test('finds the lines marked as ignored by coverage', () {
      const source = '''
final a = 1; // coverage:ignore-line
// coverage:ignore-start
final b = 2;
// coverage:ignore-end
final c = 3;''';

      expect(ignoredLines(source), {1, 2, 3, 4});
      expect(ignoredLines('// coverage:ignore-file\nfinal a = 1;'), {1, 2});
    });

    test('ignores the const constructors, which run only at compile time', () {
      const source = '''
final class NotFound implements Exception {
  const NotFound();
}

class Point {
  const Point(this.x)
    : assert(x >= 0);

  final int x;
}

class Counter {
  Counter() : count = 0;

  int count;
}''';

      expect(ignoredLines(source), {2, 6, 7});
    });
  });

  group('minimums', () {
    test('reports a layer below its minimum', () {
      expect(
        coverageViolations(
          coverage: coverage,
          sources: {'lib/core/domain/wallet.dart': ''},
          minimums: {'domain': 90},
        ),
        ['domain coverage is 75.0%, minimum 90%'],
      );
    });

    test('accepts a layer at or above its minimum', () {
      expect(
        coverageViolations(
          coverage: coverage,
          sources: {
            'lib/features/wallet/data/cached_wallet_repository.dart': '',
          },
          minimums: {'data': 80},
        ),
        isEmpty,
      );
    });

    test('leaves the lines marked as ignored out of the count', () {
      expect(
        coverageViolations(
          coverage: coverage,
          sources: {
            'lib/core/domain/wallet.dart':
                '\n\nfinal c = 3; // coverage:ignore-line',
          },
          minimums: {'domain': 90},
        ),
        isEmpty,
      );
    });

    test('reports a file of the layer that no test loads', () {
      expect(
        coverageViolations(
          coverage: coverage,
          sources: {
            'lib/features/wallet/data/cached_wallet_repository.dart': '',
            'lib/features/wallet/data/wallet_model.dart':
                'int sum(int a, int b) => a + b;',
          },
          minimums: {'data': 80},
        ),
        ['lib/features/wallet/data/wallet_model.dart has no coverage'],
      );
    });

    test('does not report a file without executable code', () {
      expect(
        coverageViolations(
          coverage: coverage,
          sources: {
            'lib/core/domain/role.dart': 'enum Role { admin, customer }',
            'lib/features/wallet/domain/wallet_repository.dart':
                'abstract interface class WalletRepository {\n'
                '  Future<int> points();\n'
                '}',
          },
          minimums: {'domain': 90},
        ),
        isEmpty,
      );
    });
  });

  test('the domain and data layers reach their minimum coverage', () {
    final report = File('coverage/lcov.info');
    final sources = {
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart'))
          file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
    };

    expect(
      report.existsSync(),
      isTrue,
      reason: 'run flutter test --coverage --exclude-tags quality first',
    );
    expect(
      coverageViolations(
        coverage: parseLcov(report.readAsStringSync()),
        sources: sources,
        minimums: {'domain': 90, 'data': 80},
      ),
      isEmpty,
    );
  });
}
