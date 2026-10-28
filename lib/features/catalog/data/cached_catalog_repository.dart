import 'dart:async';

import 'package:conecta/core/data/remote_changes.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';

class CachedCatalogRepository implements CatalogRepository {
  const CachedCatalogRepository(this._remote, this._local, this._synchronizer);

  final RemoteChanges _remote;
  final CatalogLocalDataSource _local;
  final Synchronizer _synchronizer;

  @override
  Stream<List<Fuel>> fuels() {
    unawaited(_refresh(CatalogLocalDataSource.fuelsTable));

    return _local.fuels().map(
      (fuels) => [for (final fuel in fuels) fuel.toEntity()],
    );
  }

  Future<void> _refresh(String table) async {
    try {
      await _synchronizer.sync(table, _remote);
    } on Exception {
      return;
    }
  }
}
