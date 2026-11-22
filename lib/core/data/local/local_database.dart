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
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  DateTimeColumn get checkedAt => dateTime()();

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

class PendingOperations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncedTable => text().named('table_name')();
  TextColumn get operation => text()();
  TextColumn get data => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
}
// coverage:ignore-end

@DriftDatabase(
  tables: [Preferences, SyncStates, CacheEntries, PendingOperations],
)
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.alterTable(
          TableMigration(
            syncStates,
            newColumns: [syncStates.checkedAt],
            columnTransformer: {syncStates.checkedAt: syncStates.lastSyncedAt},
          ),
        );
      }

      if (from < 3) {
        await migrator.createTable(pendingOperations);
      }
    },
  );
}
