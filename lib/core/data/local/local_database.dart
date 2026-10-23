import 'package:drift/drift.dart';

part 'local_database.g.dart';

// coverage:ignore-start
class Preferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

class SyncStates extends Table {
  TextColumn get syncedTable => text().named('table_name')();
  DateTimeColumn get lastSyncedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {syncedTable};
}

class CacheEntries extends Table {
  TextColumn get syncedTable =>
      text().named('table_name').references(SyncStates, #syncedTable)();
  TextColumn get id => text()();
  TextColumn get data => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {syncedTable, id};
}
// coverage:ignore-end

@DriftDatabase(tables: [Preferences, SyncStates, CacheEntries])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  @override
  int get schemaVersion => 1;
}
