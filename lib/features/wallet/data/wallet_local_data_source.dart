import 'dart:convert';

import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/models/fuel_model.dart';
import 'package:conecta/features/wallet/data/refueling_model.dart';
import 'package:conecta/features/wallet/data/wallet_model.dart';
import 'package:conecta/features/wallet/data/wallet_transaction_model.dart';
import 'package:drift/drift.dart';

class WalletLocalDataSource {
  const WalletLocalDataSource(this._database);

  static const fuelsTable = 'fuels';
  static const discountTypesTable = 'discount_types';
  static const walletsTable = 'wallets';
  static const fuelVolumesTable = 'wallet_fuel_volumes';
  static const discountsTable = 'discounts';
  static const transactionsTable = 'wallet_transactions';
  static const refuelingsTable = 'refuelings';
  static const _occurredAt = CustomExpression<String>(
    r"json_extract(data, '$.occurred_at')",
  );
  static const _soldAt = CustomExpression<String>(
    r"json_extract(data, '$.sold_at')",
  );

  final LocalDatabase _database;

  Stream<WalletModel?> watch() {
    final entries = _database.select(_database.cacheEntries)
      ..where(
        (entry) => entry.syncedTable.isIn([
          fuelsTable,
          discountTypesTable,
          walletsTable,
          fuelVolumesTable,
          discountsTable,
        ]),
      );

    return entries.watch().map((rows) {
      List<Json> rowsOf(String table) => [
        for (final row in rows)
          if (row.syncedTable == table) jsonDecode(row.data) as Json,
      ];

      final wallets = rowsOf(walletsTable);

      return wallets.isEmpty
          ? null
          : WalletModel(
              wallet: wallets.single,
              fuelVolumes: rowsOf(fuelVolumesTable),
              discounts: rowsOf(discountsTable),
              fuels: rowsOf(fuelsTable),
              discountTypes: rowsOf(discountTypesTable),
            );
    });
  }

  Future<List<RefuelingModel>> refuelings({
    required int offset,
    required int limit,
  }) async {
    final query = _database.select(_database.cacheEntries)
      ..where((entry) => entry.syncedTable.equals(refuelingsTable))
      ..orderBy([(_) => OrderingTerm.desc(_soldAt)])
      ..limit(limit, offset: offset);
    final fuels = _database.select(_database.cacheEntries)
      ..where((entry) => entry.syncedTable.equals(fuelsTable));
    final fuelsById = {
      for (final row in await fuels.get())
        row.id: FuelModel.fromJson(jsonDecode(row.data) as Json),
    };

    return [
      for (final row in await query.get())
        ?_refueling(jsonDecode(row.data) as Json, fuelsById),
    ];
  }

  static RefuelingModel? _refueling(Json json, Map<String, FuelModel> fuels) {
    final fuel = fuels[json['fuel_id']];

    return fuel == null ? null : RefuelingModel(json, fuel);
  }

  Future<List<WalletTransactionModel>> transactions({
    required int offset,
    required int limit,
  }) async {
    final query = _database.select(_database.cacheEntries)
      ..where((entry) => entry.syncedTable.equals(transactionsTable))
      ..orderBy([(_) => OrderingTerm.desc(_occurredAt)])
      ..limit(limit, offset: offset);

    return [
      for (final row in await query.get())
        WalletTransactionModel(jsonDecode(row.data) as Json),
    ];
  }
}
