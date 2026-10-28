import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalDatabase database;

  setUp(() async {
    database = LocalDatabase(NativeDatabase.memory());
    await database
        .into(database.syncStates)
        .insert(
          SyncStatesCompanion.insert(
            syncedTable: 'fuels',
            lastSyncedAt: DateTime.utc(2026, 10, 27),
          ),
        );
  });

  tearDown(() => database.close());

  Future<void> cache(Map<String, Object?> fuel) {
    return database
        .into(database.cacheEntries)
        .insertOnConflictUpdate(
          CacheEntriesCompanion.insert(
            syncedTable: 'fuels',
            id: fuel['id']! as String,
            data: jsonEncode(fuel),
            updatedAt: DateTime.parse(fuel['updated_at']! as String),
          ),
        );
  }

  Map<String, Object?> fuelRow(
    String id,
    String name, {
    Object price = 6.49,
    String? deletedAt,
  }) {
    return {
      'id': id,
      'name': name,
      'price_per_liter': price,
      'points_per_liter': 1.5,
      'deleted_at': deletedAt,
      'updated_at': '2026-10-27T12:10:00+00:00',
    };
  }

  test('reads the cached fuels in use, by name, with exact decimals', () async {
    await cache(fuelRow('b', 'Gasolina comum', price: 6.49));
    await cache(fuelRow('a', 'Etanol', price: '4.59'));
    await cache(fuelRow('c', 'Diesel', deletedAt: '2026-10-27T13:00:00+00:00'));

    final fuels = await CatalogLocalDataSource(database).fuels().first;

    expect(fuels.map((fuel) => fuel.name), ['Etanol', 'Gasolina comum']);
    expect(fuels.last.pricePerLiter, Decimal.parse('6.49'));
    expect(fuels.first.pricePerLiter, Decimal.parse('4.59'));
    expect(fuels.first.pointsPerLiter, Decimal.parse('1.5'));
    expect(fuels.first.updatedAt.toUtc(), DateTime.utc(2026, 10, 27, 12, 10));
  });

  test('tells about each change of the cache', () async {
    final fuels = CatalogLocalDataSource(database).fuels();

    expect(
      fuels.map((fuels) => fuels.map((fuel) => fuel.name).toList()),
      emitsInOrder([
        <String>[],
        ['Etanol'],
      ]),
    );

    await pumpEventQueue();
    await cache(fuelRow('a', 'Etanol'));
  });
}
