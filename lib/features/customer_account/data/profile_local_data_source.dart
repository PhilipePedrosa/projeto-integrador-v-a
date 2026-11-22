import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/customer_account/data/customer_account_model.dart';
import 'package:drift/drift.dart';

class ProfileLocalDataSource {
  const ProfileLocalDataSource(this._database, {this._now = DateTime.now});

  static const usersTable = 'users';
  static const profilesTable = 'profiles';
  static const _update = 'update';

  final LocalDatabase _database;
  final DateTime Function() _now;

  Stream<CustomerAccountModel?> watch() {
    final entries = _database.select(_database.cacheEntries)
      ..where((entry) => entry.syncedTable.isIn([usersTable, profilesTable]));

    return entries.watch().map((rows) {
      Json? rowOf(String table) {
        final row = rows.where((entry) => entry.syncedTable == table);

        return row.isEmpty ? null : jsonDecode(row.single.data) as Json;
      }

      final user = rowOf(usersTable);
      final profile = rowOf(profilesTable);

      return user == null || profile == null
          ? null
          : CustomerAccountModel(user: user, profile: profile);
    });
  }

  Future<void> applyLocally(Map<String, Object?> changes) async {
    final entry = await (_database.select(
      _database.cacheEntries,
    )..where((row) => row.syncedTable.equals(profilesTable))).getSingle();
    final profile = jsonDecode(entry.data) as Json;

    for (final MapEntry(:key, :value) in changes.entries) {
      final column = key.substring('p_'.length);

      if (value != null || !profile.containsKey(column)) {
        profile[column] = value;
      }
    }

    await (_database.update(_database.cacheEntries)
          ..where((row) => row.syncedTable.equals(profilesTable)))
        .write(CacheEntriesCompanion(data: Value(jsonEncode(profile))));
  }

  Future<void> enqueue(Map<String, Object?> changes) {
    return _database
        .into(_database.pendingOperations)
        .insert(
          PendingOperationsCompanion.insert(
            syncedTable: profilesTable,
            operation: _update,
            data: jsonEncode(changes),
            createdAt: _now(),
          ),
        );
  }

  Future<List<PendingOperation>> pending() {
    return (_database.select(_database.pendingOperations)
          ..where((row) => row.syncedTable.equals(profilesTable))
          ..orderBy([(row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  Future<int> count() async => (await pending()).length;

  Future<void> remove(int id) {
    return (_database.delete(
      _database.pendingOperations,
    )..where((row) => row.id.equals(id))).go();
  }

  Future<void> recordAttempt(PendingOperation operation) {
    return (_database.update(
      _database.pendingOperations,
    )..where((row) => row.id.equals(operation.id))).write(
      PendingOperationsCompanion(attempts: Value(operation.attempts + 1)),
    );
  }

  Future<void> discardLocalChanges() {
    return _database.transaction(() async {
      await (_database.delete(
        _database.cacheEntries,
      )..where((row) => row.syncedTable.equals(profilesTable))).go();
      await (_database.delete(
        _database.syncStates,
      )..where((row) => row.syncedTable.equals(profilesTable))).go();
    });
  }
}
