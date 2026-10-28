import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/catalog/data/fuel_model.dart';

class CatalogLocalDataSource {
  const CatalogLocalDataSource(this._database);

  static const fuelsTable = 'fuels';

  final LocalDatabase _database;

  Stream<List<FuelModel>> fuels() {
    final entries = _database.select(_database.cacheEntries)
      ..where((entry) => entry.syncedTable.equals(fuelsTable));

    return entries.watch().map(
      (rows) =>
          rows
              .map(
                (row) => FuelModel.fromJson(
                  jsonDecode(row.data) as Map<String, Object?>,
                ),
              )
              .where((fuel) => !fuel.deleted)
              .toList()
            ..sort((first, second) => first.name.compareTo(second.name)),
    );
  }
}
