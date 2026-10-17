import 'package:conecta/core/data/local/local_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalDatabase database;

  setUp(() => database = LocalDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  test('the preferences table has the columns of diagram er05', () async {
    final rows = await database
        .customSelect('PRAGMA table_info(preferences)')
        .get();

    final columns = {
      for (final row in rows)
        row.read<String>('name'): (
          type: row.read<String>('type'),
          notNull: row.read<int>('notnull') == 1,
          primaryKey: row.read<int>('pk') == 1,
        ),
    };

    expect(columns, {
      'key': (type: 'TEXT', notNull: true, primaryKey: true),
      'value': (type: 'TEXT', notNull: true, primaryKey: false),
    });
  });
}
