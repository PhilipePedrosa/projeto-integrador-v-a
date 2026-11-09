import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';

abstract interface class WalletRepository {
  Stream<Wallet?> watch();

  Future<List<WalletTransaction>> transactions({required int page});

  Future<void> synchronize();

  Future<DateTime?> lastSynchronizedAt();
}
