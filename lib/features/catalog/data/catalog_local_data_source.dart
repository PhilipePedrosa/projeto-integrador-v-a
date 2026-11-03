import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/catalog/data/discount_type_model.dart';
import 'package:conecta/features/catalog/data/fuel_model.dart';
import 'package:conecta/features/catalog/data/product_model.dart';

class CatalogLocalDataSource {
  const CatalogLocalDataSource(this._database);

  static const fuelsTable = 'fuels';
  static const productsTable = 'products';
  static const discountTypesTable = 'discount_types';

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

  Stream<List<DiscountTypeModel>> discountTypes() {
    final entries = _database.select(_database.cacheEntries)
      ..where(
        (entry) => entry.syncedTable.isIn([fuelsTable, discountTypesTable]),
      );

    return entries.watch().map((rows) {
      Iterable<Map<String, Object?>> rowsOf(String table) => rows
          .where((row) => row.syncedTable == table)
          .map((row) => jsonDecode(row.data) as Map<String, Object?>);

      final fuels = {
        for (final fuel in rowsOf(fuelsTable).map(FuelModel.fromJson))
          fuel.id: fuel,
      };

      return [
        for (final json in rowsOf(discountTypesTable))
          if (json['deleted_at'] == null && fuels[json['fuel_id']] != null)
            DiscountTypeModel.fromJson(json, fuels[json['fuel_id']]!),
      ]..sort(_byFuelAndMilestone);
    });
  }

  static int _byFuelAndMilestone(
    DiscountTypeModel first,
    DiscountTypeModel second,
  ) {
    final byFuel = first.fuel.name.compareTo(second.fuel.name);

    return byFuel != 0
        ? byFuel
        : first.milestoneLiters.compareTo(second.milestoneLiters);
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
