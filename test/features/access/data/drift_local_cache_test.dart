import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/access/data/drift_local_cache.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalDatabase database;

  setUp(() => database = LocalDatabase(NativeDatabase.memory()));
  tearDown(() => database.close());

  test('clears the cache and the sync states, and keeps the preferences '
      '(sd42)', () async {
    final syncedAt = DateTime.utc(2026, 10, 21, 22);
    await database
        .into(database.preferences)
        .insert(PreferencesCompanion.insert(key: 'theme', value: 'dark'));
    await database
        .into(database.syncStates)
        .insert(
          SyncStatesCompanion.insert(
            syncedTable: 'wallets',
            lastSyncedAt: Value(syncedAt),
            checkedAt: syncedAt,
          ),
        );
    await database
        .into(database.cacheEntries)
        .insert(
          CacheEntriesCompanion.insert(
            syncedTable: 'wallets',
            id: 'wallet-1',
            data: '{}',
            updatedAt: syncedAt,
          ),
        );

    await DriftLocalCache(database).clear();

    expect(await database.select(database.cacheEntries).get(), isEmpty);
    expect(await database.select(database.syncStates).get(), isEmpty);
    expect(await database.select(database.preferences).get(), hasLength(1));
  });

  test(
    'also forgets the changes that were waiting for the connection',
    () async {
      await database
          .into(database.pendingOperations)
          .insert(
            PendingOperationsCompanion.insert(
              syncedTable: 'profiles',
              operation: 'update',
              data: '{}',
              createdAt: DateTime.utc(2026, 11, 30, 19),
            ),
          );

      await DriftLocalCache(database).clear();

      expect(await database.select(database.pendingOperations).get(), isEmpty);
    },
  );
}
