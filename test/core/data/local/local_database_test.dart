import 'dart:io';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Column = ({String type, bool notNull, bool primaryKey});

const er05 = 'docs/diagramas/entidade-relacionamento/er05-aparelho.puml';
const sqliteTypes = {
  'text': 'TEXT',
  'datetime': 'INTEGER',
  'integer': 'INTEGER',
};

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

  for (final table in ['sync_states', 'cache_entries', 'pending_operations']) {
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

  test('keeps the cache of version 1 when the schema changes to version 2', () async {
    final upgraded = LocalDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute(
              'CREATE TABLE preferences (key TEXT NOT NULL PRIMARY KEY, '
              'value TEXT NOT NULL)',
            )
            ..execute(
              'CREATE TABLE sync_states (table_name TEXT NOT NULL PRIMARY KEY, '
              'last_synced_at INTEGER NOT NULL)',
            )
            ..execute(
              'CREATE TABLE cache_entries (table_name TEXT NOT NULL '
              'REFERENCES sync_states (table_name), id TEXT NOT NULL, '
              'data TEXT NOT NULL, updated_at INTEGER NOT NULL, '
              'PRIMARY KEY (table_name, id))',
            )
            ..execute("INSERT INTO sync_states VALUES ('fuels', 1793000000)")
            ..execute(
              "INSERT INTO cache_entries VALUES ('fuels', 'a', '{}', 1793000000)",
            )
            ..execute('PRAGMA user_version = 1');
        },
      ),
    );

    final state = await upgraded.select(upgraded.syncStates).getSingle();
    final entries = await upgraded.select(upgraded.cacheEntries).get();

    expect(state.lastSyncedAt, state.checkedAt);
    expect(state.checkedAt.millisecondsSinceEpoch, 1793000000 * 1000);
    expect(entries.single.id, 'a');
    await upgraded.close();
  });

  test('keeps the cache of version 2 when the schema changes to version 3, '
      'which adds the queue of pending operations', () async {
    final upgraded = LocalDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute(
              'CREATE TABLE preferences (key TEXT NOT NULL PRIMARY KEY, '
              'value TEXT NOT NULL)',
            )
            ..execute(
              'CREATE TABLE sync_states (table_name TEXT NOT NULL PRIMARY KEY, '
              'last_synced_at INTEGER NULL, checked_at INTEGER NOT NULL)',
            )
            ..execute(
              'CREATE TABLE cache_entries (table_name TEXT NOT NULL '
              'REFERENCES sync_states (table_name), id TEXT NOT NULL, '
              'data TEXT NOT NULL, updated_at INTEGER NOT NULL, '
              'PRIMARY KEY (table_name, id))',
            )
            ..execute(
              "INSERT INTO sync_states VALUES ('fuels', 1793000000, 1793000000)",
            )
            ..execute(
              "INSERT INTO cache_entries VALUES ('fuels', 'a', '{}', 1793000000)",
            )
            ..execute('PRAGMA user_version = 2');
        },
      ),
    );

    final entries = await upgraded.select(upgraded.cacheEntries).get();
    final pending = await upgraded.select(upgraded.pendingOperations).get();

    expect(entries.single.id, 'a');
    expect(pending, isEmpty);
    await upgraded.close();
  });
}
