import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalDatabase database;

  setUp(() async {
    database = LocalDatabase(NativeDatabase.memory());

    for (final table in ['fuels', 'products', 'discount_types']) {
      await database
          .into(database.syncStates)
          .insert(
            SyncStatesCompanion.insert(
              syncedTable: table,
              lastSyncedAt: Value(DateTime.utc(2026, 10, 27)),
              checkedAt: DateTime.utc(2026, 10, 27),
            ),
          );
    }
  });

  tearDown(() => database.close());

  Future<void> cache(Map<String, Object?> fuel, {String table = 'fuels'}) {
    return database
        .into(database.cacheEntries)
        .insertOnConflictUpdate(
          CacheEntriesCompanion.insert(
            syncedTable: table,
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

  test('reads the cached products in the store, by name', () async {
    Map<String, Object?> productRow(
      String id,
      String name, {
      String? deletedAt,
    }) {
      return {
        'id': id,
        'name': name,
        'image_path': '$id.jpg',
        'price': 30,
        'points_cost': '250.5',
        'deleted_at': deletedAt,
        'updated_at': '2026-10-29T12:10:00+00:00',
      };
    }

    await cache(productRow('b', 'Caneca'), table: 'products');
    await cache(productRow('a', 'Boné'), table: 'products');
    await cache(
      productRow('c', 'Chaveiro', deletedAt: '2026-10-29T13:00:00+00:00'),
      table: 'products',
    );
    await cache(fuelRow('f', 'Etanol'));

    final products = await CatalogLocalDataSource(database).products().first;

    expect(products.map((product) => product.name), ['Boné', 'Caneca']);
    expect(products.first.imagePath, 'a.jpg');
    expect(products.first.price, Decimal.parse('30'));
    expect(products.first.pointsCost, Decimal.parse('250.5'));
  });

  test('reads the cached types of discount in use with their fuels', () async {
    Map<String, Object?> typeRow(
      String id,
      String fuelId,
      Object milestone, {
      String? deletedAt,
    }) {
      return {
        'id': id,
        'fuel_id': fuelId,
        'amount': 20,
        'milestone_liters': milestone,
        'validity_days': 30,
        'non_cumulative': true,
        'deleted_at': deletedAt,
        'updated_at': '2026-10-30T12:10:00+00:00',
      };
    }

    await cache(fuelRow('g', 'Gasolina comum'));
    await cache(fuelRow('e', 'Etanol'));
    await cache(typeRow('t1', 'g', 500), table: 'discount_types');
    await cache(typeRow('t2', 'g', '200.5'), table: 'discount_types');
    await cache(typeRow('t3', 'e', 100), table: 'discount_types');
    await cache(
      typeRow('t4', 'e', 300, deletedAt: '2026-10-30T13:00:00+00:00'),
      table: 'discount_types',
    );

    final types = await CatalogLocalDataSource(database).discountTypes().first;

    expect(types.map((type) => type.id), ['t3', 't2', 't1']);
    expect(types[1].fuel.name, 'Gasolina comum');
    expect(types[1].milestoneLiters, Decimal.parse('200.5'));
    expect(types[1].validityDays, 30);
    expect(types[1].nonCumulative, isTrue);
  });
}
