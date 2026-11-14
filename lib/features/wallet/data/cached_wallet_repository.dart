import 'package:conecta/core/data/remote_changes.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/core/domain/refueling.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';
import 'package:conecta/features/wallet/data/wallet_local_data_source.dart';
import 'package:conecta/features/wallet/domain/wallet_repository.dart';

class CachedWalletRepository implements WalletRepository {
  const CachedWalletRepository(this._remote, this._local, this._synchronizer);

  static const _tables = [
    WalletLocalDataSource.fuelsTable,
    WalletLocalDataSource.discountTypesTable,
    WalletLocalDataSource.walletsTable,
    WalletLocalDataSource.fuelVolumesTable,
    WalletLocalDataSource.discountsTable,
    WalletLocalDataSource.transactionsTable,
    WalletLocalDataSource.refuelingsTable,
  ];

  final RemoteChanges _remote;
  final WalletLocalDataSource _local;
  final Synchronizer _synchronizer;

  @override
  Stream<Wallet?> watch() => _local.watch().map((model) => model?.toEntity());

  @override
  Future<List<WalletTransaction>> transactions({required int page}) async {
    final models = await _local.transactions(
      offset: page * Synchronizer.pageSize,
      limit: Synchronizer.pageSize,
    );

    return [for (final model in models) model.toEntity()];
  }

  @override
  Future<List<Refueling>> refuelings({required int page}) async {
    final models = await _local.refuelings(
      offset: page * Synchronizer.pageSize,
      limit: Synchronizer.pageSize,
    );

    return [for (final model in models) model.toEntity()];
  }

  @override
  Future<void> synchronize() async {
    for (final table in _tables) {
      await _synchronizer.sync(table, _remote);
    }
  }

  @override
  Future<DateTime?> lastSynchronizedAt() {
    return _synchronizer.checkedAt(_tables.last);
  }
}
