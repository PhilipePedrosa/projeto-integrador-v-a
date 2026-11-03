import 'dart:typed_data';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/features/catalog/data/cached_catalog_repository.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:conecta/features/catalog/data/catalog_remote_data_source.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeCatalogRemote implements CatalogRemoteDataSource {
  final tables = <String, List<Map<String, Object?>>>{};
  final requests = <String>[];
  final calls = <String>[];

  set rows(List<Map<String, Object?>> rows) => tables['fuels'] = rows;

  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) async {
    requests.add(table);

    return [
      for (final row in tables[table] ?? const <Map<String, Object?>>[])
        if (since == null ||
            DateTime.parse(row['updated_at']! as String).isAfter(since))
          row,
    ];
  }

  @override
  Future<void> saveFuel(FuelDraft draft) async {
    calls.add('save ${draft.name}');
    rows = [
      {
        'id': 'a',
        'name': draft.name,
        'price_per_liter': '${draft.pricePerLiter}',
        'points_per_liter': '${draft.pointsPerLiter}',
        'deleted_at': null,
        'updated_at': '2026-10-28T22:30:00+00:00',
      },
    ];
  }

  @override
  Future<void> deleteFuel(String id) async {
    calls.add('delete $id');
    tables['fuels'] = [
      {
        ...tables['fuels']!.single,
        'deleted_at': '2026-10-28T22:40:00+00:00',
        'updated_at': '2026-10-28T22:40:00+00:00',
      },
    ];
  }

  @override
  Future<String> uploadImage(PickedImage image) async {
    calls.add('upload ${image.extension}');

    return 'new.${image.extension}';
  }

  @override
  Future<void> saveProduct(ProductDraft draft, {String? imagePath}) async {
    calls.add('save ${draft.name} with ${imagePath ?? 'the same image'}');
    tables['products'] = [
      {
        'id': draft.id ?? 'p',
        'name': draft.name,
        'image_path': imagePath ?? 'old.jpg',
        'price': '${draft.price}',
        'points_cost': '${draft.pointsCost}',
        'deleted_at': null,
        'updated_at': '2026-10-29T22:30:00+00:00',
      },
    ];
  }

  @override
  Future<void> deleteProduct(String id) async {
    calls.add('delete product $id');
    tables['products'] = [
      {
        ...tables['products']!.single,
        'deleted_at': '2026-10-29T22:40:00+00:00',
        'updated_at': '2026-10-29T22:40:00+00:00',
      },
    ];
  }

  @override
  Future<void> saveDiscountType(DiscountTypeDraft draft) async {
    calls.add('save discount of ${draft.fuelId}');
    tables['fuels'] = [
      {
        'id': 'g',
        'name': 'Gasolina comum',
        'price_per_liter': 6.49,
        'points_per_liter': 1,
        'deleted_at': null,
        'updated_at': '2026-10-30T22:00:00+00:00',
      },
    ];
    tables['discount_types'] = [
      {
        'id': draft.id ?? 't',
        'fuel_id': draft.fuelId,
        'amount': '${draft.amount}',
        'milestone_liters': '${draft.milestoneLiters}',
        'validity_days': draft.validityDays,
        'non_cumulative': draft.nonCumulative,
        'deleted_at': null,
        'updated_at': '2026-10-30T22:30:00+00:00',
      },
    ];
  }

  @override
  Future<void> deleteDiscountType(String id) async {
    calls.add('delete discount $id');
    tables['discount_types'] = [
      {
        ...tables['discount_types']!.single,
        'deleted_at': '2026-10-30T22:40:00+00:00',
        'updated_at': '2026-10-30T22:40:00+00:00',
      },
    ];
  }

  @override
  String imageUrl(String path) => 'https://station.test/products/$path';
}

class OfflineRemoteChanges extends FakeCatalogRemote {
  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) {
    throw Exception('offline');
  }
}

void main() {
  late LocalDatabase database;

  setUp(() => database = LocalDatabase(NativeDatabase.memory()));

  tearDown(() => database.close());

  CachedCatalogRepository repository(FakeCatalogRemote remote) {
    return CachedCatalogRepository(
      remote,
      CatalogLocalDataSource(database),
      Synchronizer(database),
    );
  }

  test('shows the cache and then the fuels synchronized with the server '
      '(sd16)', () async {
    final remote = FakeCatalogRemote()
      ..rows = [
        {
          'id': 'a',
          'name': 'Etanol',
          'price_per_liter': 4.59,
          'points_per_liter': 1,
          'deleted_at': null,
          'updated_at': '2026-10-27T12:10:00+00:00',
        },
      ];

    final names = repository(remote)
        .fuels()
        .map((fuels) => fuels.map((fuel) => fuel.name).toList());

    await expectLater(
      names,
      emitsInOrder([
        <String>[],
        ['Etanol'],
      ]),
    );
    expect(remote.requests.single, 'fuels');
  });

  test('keeps showing the cache without a connection', () async {
    final fuels = repository(OfflineRemoteChanges()).fuels();

    expect(await fuels.first, isEmpty);
  });

  test('saves the fuel on the server and brings it to the cache', () async {
    final remote = FakeCatalogRemote();
    final catalog = repository(remote);

    await catalog.saveFuel(
      FuelDraft(
        name: 'Etanol',
        pricePerLiter: Decimal.parse('4.59'),
        pointsPerLiter: Decimal.one,
      ),
    );

    final fuels = await CatalogLocalDataSource(database).fuels().first;

    expect(remote.calls, ['save Etanol']);
    expect(fuels.single.name, 'Etanol');
  });

  test(
    'deletes the fuel on the server and takes it out of the cache',
    () async {
      final remote = FakeCatalogRemote();
      final catalog = repository(remote);

      await catalog.saveFuel(
        FuelDraft(
          name: 'Etanol',
          pricePerLiter: Decimal.parse('4.59'),
          pointsPerLiter: Decimal.one,
        ),
      );
      await catalog.deleteFuel('a');

      expect(remote.calls.last, 'delete a');
      expect(await CatalogLocalDataSource(database).fuels().first, isEmpty);
    },
  );

  group('products (sd31)', () {
    final draft = ProductDraft(
      name: 'Boné',
      price: Decimal.parse('30'),
      pointsCost: Decimal.parse('250'),
    );

    test('uploads the new image, saves the product and shows it with the '
        'public address of the image', () async {
      final remote = FakeCatalogRemote();
      final catalog = repository(remote);

      await catalog.saveProduct(
        draft,
        PickedImage(bytes: Uint8List(3), extension: 'png'),
      );

      final products = await catalog.products().first;

      expect(remote.calls, ['upload png', 'save Boné with new.png']);
      expect(products.single.name, 'Boné');
      expect(products.single.imageUrl, 'https://station.test/products/new.png');
    });

    test('keeps the image of a changed product without a new one', () async {
      final remote = FakeCatalogRemote();

      await repository(remote).saveProduct(draft, null);

      expect(remote.calls, ['save Boné with the same image']);
    });

    test('deletes the product and takes it out of the store', () async {
      final remote = FakeCatalogRemote();
      final catalog = repository(remote);

      await catalog.saveProduct(draft, null);
      await catalog.deleteProduct('p');

      expect(remote.calls.last, 'delete product p');
      expect(await catalog.products().first, isEmpty);
    });
  });

  group('types of discount (sd32)', () {
    final draft = DiscountTypeDraft(
      fuelId: 'g',
      amount: Decimal.parse('20'),
      milestoneLiters: Decimal.parse('200'),
      validityDays: 30,
      nonCumulative: false,
    );

    test('saves the type and shows it with its fuel', () async {
      final remote = FakeCatalogRemote();
      final catalog = repository(remote);

      await catalog.saveDiscountType(draft);

      final types = await catalog.discountTypes().first;

      expect(remote.calls, ['save discount of g']);
      expect(types.single.fuel.name, 'Gasolina comum');
      expect(types.single.amount, Decimal.parse('20'));
    });

    test('deletes the type and takes it out of the list', () async {
      final remote = FakeCatalogRemote();
      final catalog = repository(remote);

      await catalog.saveDiscountType(draft);
      await catalog.deleteDiscountType('t');

      expect(remote.calls.last, 'delete discount t');
      expect(await catalog.discountTypes().first, isEmpty);
    });
  });
}
