import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/remote_changes.dart';
import 'package:drift/drift.dart';

class Synchronizer {
  const Synchronizer(this._database, {this._now = DateTime.now});

  static const pageSize = 50;

  final LocalDatabase _database;
  final DateTime Function() _now;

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

    await _database
        .into(_database.syncStates)
        .insert(
          SyncStatesCompanion.insert(syncedTable: table, checkedAt: _now()),
          onConflict: DoUpdate(
            (_) => SyncStatesCompanion(checkedAt: Value(_now())),
          ),
        );
  }

  Future<DateTime?> checkedAt(String table) async {
    return (await _state(table))?.checkedAt;
  }

  Future<DateTime?> _lastSyncedAt(String table) async {
    return (await _state(table))?.lastSyncedAt;
  }

  Future<SyncState?> _state(String table) {
    return (_database.select(
      _database.syncStates,
    )..where((state) => state.syncedTable.equals(table))).getSingleOrNull();
  }

  Future<void> _store(String table, List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) {
      return;
    }

    final newest = rows
        .map((row) => DateTime.parse(row['updated_at']! as String))
        .reduce((first, second) => first.isAfter(second) ? first : second);

    await _database.transaction(() async {
      final previous = await _state(table);
      final lastSyncedAt = previous?.lastSyncedAt;

      await _database
          .into(_database.syncStates)
          .insertOnConflictUpdate(
            SyncStatesCompanion.insert(
              syncedTable: table,
              lastSyncedAt: Value(
                lastSyncedAt != null && lastSyncedAt.isAfter(newest)
                    ? lastSyncedAt
                    : newest,
              ),
              checkedAt: previous?.checkedAt ?? _now(),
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
