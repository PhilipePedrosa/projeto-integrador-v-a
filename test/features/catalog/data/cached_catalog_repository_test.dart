import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/features/catalog/data/cached_catalog_repository.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:conecta/features/catalog/data/catalog_remote_data_source.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sync_fakes.dart';

class FakeCatalogRemote extends FakeRemoteChanges
    implements CatalogRemoteDataSource {
  FakeCatalogRemote() : super([]);

  final calls = <String>[];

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
    rows = [
      {
        ...rows.single,
        'deleted_at': '2026-10-28T22:40:00+00:00',
        'updated_at': '2026-10-28T22:40:00+00:00',
      },
    ];
  }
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
    expect(remote.requests.single.$1, 'fuels');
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
}
