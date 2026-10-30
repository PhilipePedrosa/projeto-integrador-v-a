import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/catalog/data/fuel_model.dart';
import 'package:conecta/features/catalog/data/product_model.dart';

class CatalogLocalDataSource {
  const CatalogLocalDataSource(this._database);

  static const fuelsTable = 'fuels';
  static const productsTable = 'products';

  final LocalDatabase _database;

  Stream<List<FuelModel>> fuels() {
    return _watch(fuelsTable, FuelModel.fromJson).map(
      (fuels) =>
          fuels.where((fuel) => !fuel.deleted).toList()
            ..sort((first, second) => first.name.compareTo(second.name)),
    );
  }

  Stream<List<ProductModel>> products() {
    return _watch(productsTable, ProductModel.fromJson).map(
      (products) =>
          products.where((product) => !product.deleted).toList()
            ..sort((first, second) => first.name.compareTo(second.name)),
    );
  }

  Stream<List<T>> _watch<T>(
    String table,
    T Function(Map<String, Object?> json) fromJson,
  ) {
    final entries = _database.select(_database.cacheEntries)
      ..where((entry) => entry.syncedTable.equals(table));

    return entries.watch().map(
      (rows) => [
        for (final row in rows)
          fromJson(jsonDecode(row.data) as Map<String, Object?>),
      ],
    );
  }
}
