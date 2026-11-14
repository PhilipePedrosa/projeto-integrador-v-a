import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sync_fakes.dart';

Map<String, Object?> row(String id, String updatedAt, {String name = ''}) {
  return {'id': id, 'name': name, 'updated_at': updatedAt};
}

void main() {
  final checkTime = DateTime.utc(2026, 11, 9, 23, 14);
  late LocalDatabase database;
  late Synchronizer synchronizer;

  setUp(() {
    database = LocalDatabase(NativeDatabase.memory());
    synchronizer = Synchronizer(database, now: () => checkTime);
  });

  tearDown(() => database.close());

  Future<Map<String, String>> cached() async {
    final entries = await database.select(database.cacheEntries).get();

    return {for (final entry in entries) entry.id: entry.data};
  }

  Future<DateTime?> lastSyncedAt() async {
    final state = await (database.select(
      database.syncStates,
    )..where((state) => state.syncedTable.equals('fuels'))).getSingleOrNull();

    return state?.lastSyncedAt?.toUtc();
  }

  test('keeps the records of the table in the cache (sd16, RNF10)', () async {
    await synchronizer.sync(
      'fuels',
      FakeRemoteChanges([
        row('a', '2026-10-27T12:00:00Z', name: 'Etanol'),
        row('b', '2026-10-27T13:00:00Z'),
      ]),
    );

    final entries = await cached();

    expect(entries.keys, unorderedEquals(['a', 'b']));
    expect(jsonDecode(entries['a']!), containsPair('name', 'Etanol'));
    expect(await lastSyncedAt(), DateTime.utc(2026, 10, 27, 13));
  });

  test(
    'asks only for the records changed since the last synchronization',
    () async {
      final remote = FakeRemoteChanges([row('a', '2026-10-27T12:00:00Z')]);

      await synchronizer.sync('fuels', remote);

      remote.rows = [
        row('a', '2026-10-27T12:00:00Z'),
        row('b', '2026-10-27T15:00:00Z'),
      ];

      await synchronizer.sync('fuels', remote);

      expect(remote.requests.last.$2?.toUtc(), DateTime.utc(2026, 10, 27, 12));
      expect(await lastSyncedAt(), DateTime.utc(2026, 10, 27, 15));
    },
  );

  test('replaces the cached record that changed', () async {
    final remote = FakeRemoteChanges([
      row('a', '2026-10-27T12:00:00Z', name: 'Etanol'),
    ]);

    await synchronizer.sync('fuels', remote);

    remote.rows = [row('a', '2026-10-27T16:00:00Z', name: 'Etanol aditivado')];

    await synchronizer.sync('fuels', remote);

    expect(
      jsonDecode((await cached())['a']!),
      containsPair('name', 'Etanol aditivado'),
    );
  });

  test('reads the changes in pages of 50 records', () async {
    final remote = FakeRemoteChanges([
      for (var index = 0; index < 53; index++)
        row('$index', DateTime.utc(2026, 10, 27, 0, index).toIso8601String()),
    ]);

    await synchronizer.sync('fuels', remote);

    expect(remote.requests.map((request) => (request.$3, request.$4)), [
      (0, 50),
      (50, 50),
    ]);
    expect(await cached(), hasLength(53));
  });

  test('moves to the following page until the last one', () async {
    final remote = FakeRemoteChanges([
      for (var index = 0; index < 120; index++)
        row('$index', DateTime.utc(2026, 10, 27, 0, index).toIso8601String()),
    ]);

    await synchronizer.sync('fuels', remote);

    expect(remote.requests.map((request) => request.$3), [0, 50, 100]);
    expect(await cached(), hasLength(120));
  });

  test('keeps the last synchronization when nothing changed', () async {
    final remote = FakeRemoteChanges([row('a', '2026-10-27T12:00:00Z')]);

    await synchronizer.sync('fuels', remote);
    await synchronizer.sync('fuels', remote);

    expect(await lastSyncedAt(), DateTime.utc(2026, 10, 27, 12));
  });

  test('records when the table was checked, even without changes '
      '(HU13 criterion 3)', () async {
    await synchronizer.sync('fuels', FakeRemoteChanges([]));

    expect((await synchronizer.checkedAt('fuels'))?.toUtc(), checkTime);
    expect(await lastSyncedAt(), isNull);
  });

  test('keeps the previous check when the synchronization fails', () async {
    await synchronizer.sync('fuels', FakeRemoteChanges([]));

    final failing = Synchronizer(
      database,
      now: () => checkTime.add(const Duration(hours: 1)),
    );

    await expectLater(
      failing.sync('fuels', FailingRemoteChanges()),
      throwsA(isA<Exception>()),
    );
    expect((await synchronizer.checkedAt('fuels'))?.toUtc(), checkTime);
  });

  test('has no check before the first synchronization', () async {
    expect(await synchronizer.checkedAt('fuels'), isNull);
  });
}
