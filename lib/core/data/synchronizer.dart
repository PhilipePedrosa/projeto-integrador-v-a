import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/remote_changes.dart';

class Synchronizer {
  const Synchronizer(this._database);

  static const pageSize = 50;

  final LocalDatabase _database;

  Future<void> sync(String table, RemoteChanges remote) async {
    final since = await _lastSyncedAt(table);
    var offset = 0;
    List<Map<String, Object?>> page;

    do {
      page = await remote.changedSince(
        table,
        since,
        offset: offset,
        limit: pageSize,
      );
      await _store(table, page);
      offset += pageSize;
    } while (page.length == pageSize);
  }

  Future<DateTime?> _lastSyncedAt(String table) async {
    final state = await (_database.select(
      _database.syncStates,
    )..where((state) => state.syncedTable.equals(table))).getSingleOrNull();

    return state?.lastSyncedAt;
  }

  Future<void> _store(String table, List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) {
      return;
    }

    final newest = rows
        .map((row) => DateTime.parse(row['updated_at']! as String))
        .reduce((first, second) => first.isAfter(second) ? first : second);

    await _database.transaction(() async {
      final previous = await _lastSyncedAt(table);

      await _database
          .into(_database.syncStates)
          .insertOnConflictUpdate(
            SyncStatesCompanion.insert(
              syncedTable: table,
              lastSyncedAt: previous != null && previous.isAfter(newest)
                  ? previous
                  : newest,
            ),
          );
      await _database.batch(
        (batch) => batch.insertAllOnConflictUpdate(_database.cacheEntries, [
          for (final row in rows)
            CacheEntriesCompanion.insert(
              syncedTable: table,
              id: row['id']! as String,
              data: jsonEncode(row),
              updatedAt: DateTime.parse(row['updated_at']! as String),
            ),
        ]),
      );
    });
  }
}
