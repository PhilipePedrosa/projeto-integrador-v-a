import 'dart:io';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Column = ({String type, bool notNull, bool primaryKey});

const er05 = 'docs/diagramas/entidade-relacionamento/er05-aparelho.puml';
const sqliteTypes = {'text': 'TEXT', 'datetime': 'INTEGER'};

Map<String, Column> diagramColumns(String entity) {
  final diagram = File(er05).readAsStringSync();
  final body = RegExp('entity $entity \\{([^}]*)\\}').firstMatch(diagram)!;
  final column = RegExp(r'^\s*(\*?)\s*(\w+) : (\w+)(.*)$', multiLine: true);

  return {
    for (final match in column.allMatches(body.group(1)!))
      match.group(2)!: (
        type: sqliteTypes[match.group(3)]!,
        notNull: match.group(1) == '*',
        primaryKey: match.group(4)!.contains('<<PK>>'),
      ),
  };
}

void main() {
  late LocalDatabase database;

  setUp(() => database = LocalDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  Future<Map<String, Column>> tableColumns(String table) async {
    final rows = await database.customSelect('PRAGMA table_info($table)').get();

    return {
      for (final row in rows)
        row.read<String>('name'): (
          type: row.read<String>('type'),
          notNull: row.read<int>('notnull') == 1,
          primaryKey: row.read<int>('pk') > 0,
        ),
    };
  }

  test(
    'the preferences table matches entity preferences of diagram er05',
    () async {
      expect(await tableColumns('preferences'), diagramColumns('preferences'));
    },
  );

  for (final table in ['sync_states', 'cache_entries']) {
    test('the $table table matches entity $table of diagram er05', () async {
      expect(await tableColumns(table), diagramColumns(table));
    });
  }

  test(
    'each cache entry belongs to a synced table, as in diagram er05',
    () async {
      final keys = await database
          .customSelect('PRAGMA foreign_key_list(cache_entries)')
          .get();

      expect(
        keys.map(
          (key) => (
            key.read<String>('table'),
            key.read<String>('from'),
            key.read<String>('to'),
          ),
        ),
        [('sync_states', 'table_name', 'table_name')],
      );
    },
  );
}
