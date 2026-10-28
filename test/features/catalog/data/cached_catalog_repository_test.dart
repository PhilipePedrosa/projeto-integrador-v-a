import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/features/catalog/data/cached_catalog_repository.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sync_fakes.dart';

class OfflineRemoteChanges extends FakeRemoteChanges {
  OfflineRemoteChanges() : super([]);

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

  CachedCatalogRepository repository(FakeRemoteChanges remote) {
    return CachedCatalogRepository(
      remote,
      CatalogLocalDataSource(database),
      Synchronizer(database),
    );
  }

  test('shows the cache and then the fuels synchronized with the server '
      '(sd16)', () async {
    final remote = FakeRemoteChanges([
      {
        'id': 'a',
        'name': 'Etanol',
        'price_per_liter': 4.59,
        'points_per_liter': 1,
        'deleted_at': null,
        'updated_at': '2026-10-27T12:10:00+00:00',
      },
    ]);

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
}
