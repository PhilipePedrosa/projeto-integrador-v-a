@Tags(['quality', 'architecture'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'dependency_rules.dart';

void main() {
  List<int> brokenRules(String file, String import) {
    return checkImports({
      file: [import],
    }).map((violation) => violation.rule).toList();
  }

  group('rule 1: a domain layer imports no data or presentation layer', () {
    test('rejects a domain file importing its data layer', () {
      expect(
        brokenRules(
          'lib/features/wallet/domain/get_wallet.dart',
          'package:conecta/features/wallet/data/cached_wallet_repository.dart',
        ),
        [1],
      );
    });

    test('rejects a domain file importing a presentation layer', () {
      expect(
        brokenRules(
          'lib/core/domain/wallet.dart',
          'package:conecta/core/presentation/theme/conecta_theme.dart',
        ),
        [1],
      );
    });

    test('rejects a domain file importing supabase_flutter', () {
      expect(
        brokenRules(
          'lib/features/access/domain/sign_in.dart',
          'package:supabase_flutter/supabase_flutter.dart',
        ),
        [1],
      );
    });

    test('resolves relative imports before checking', () {
      expect(
        brokenRules(
          'lib/features/wallet/domain/get_wallet.dart',
          '../data/cached_wallet_repository.dart',
        ),
        [1],
      );
    });
  });

  group('rule 2: a presentation layer imports no data layer', () {
    test('rejects a presentation file importing a data layer', () {
      expect(
        brokenRules(
          'lib/features/wallet/presentation/wallet_cubit.dart',
          'package:conecta/core/data/local/local_database.dart',
        ),
        [2],
      );
    });

    test('accepts a presentation file importing its domain layer', () {
      expect(
        brokenRules(
          'lib/features/wallet/presentation/wallet_cubit.dart',
          'package:conecta/features/wallet/domain/get_wallet.dart',
        ),
        isEmpty,
      );
    });
  });

  group('rule 3: a feature imports only the domain layer of another', () {
    test('rejects a feature importing the data layer of another', () {
      expect(
        brokenRules(
          'lib/features/wallet/data/cached_wallet_repository.dart',
          'package:conecta/features/catalog/data/cached_catalog_repository.dart',
        ),
        [3],
      );
    });

    test('accepts a feature importing the domain layer of another', () {
      expect(
        brokenRules(
          'lib/features/wallet/domain/get_wallet.dart',
          'package:conecta/features/catalog/domain/catalog_repository.dart',
        ),
        isEmpty,
      );
    });
  });

  group('rule 4: core imports nothing from features or app', () {
    test('rejects core importing a feature', () {
      expect(
        brokenRules(
          'lib/core/data/local/local_database.dart',
          'package:conecta/features/wallet/domain/get_wallet.dart',
        ),
        [4],
      );
    });

    test('rejects core importing app', () {
      expect(
        brokenRules(
          'lib/core/presentation/components/brand_logo.dart',
          'package:conecta/app/conecta_app.dart',
        ),
        [4],
      );
    });
  });

  group('rule 5: only main.dart imports data layers outside the layers', () {
    test('rejects app importing a data layer', () {
      expect(
        brokenRules(
          'lib/app/conecta_app.dart',
          'package:conecta/core/data/local/local_database.dart',
        ),
        [5],
      );
    });

    test('accepts main.dart importing a data layer', () {
      expect(
        brokenRules(
          'lib/main.dart',
          'package:conecta/features/access/data/supabase_auth_repository.dart',
        ),
        isEmpty,
      );
    });
  });

  test('a violation names the file, the import and the rule', () {
    final violation = checkImports({
      'lib/app/conecta_app.dart': [
        'package:conecta/core/data/local/local_database.dart',
      ],
    }).single;

    expect(
      violation.toString(),
      'lib/app/conecta_app.dart imports '
      'package:conecta/core/data/local/local_database.dart, breaking rule 5',
    );
  });

  test('the code in lib follows the dependency rules', () {
    expect(checkDirectory(Directory('lib')), isEmpty);
  });
}
