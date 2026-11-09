import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class WalletState {
  const WalletState({
    this.wallet,
    this.availableDiscounts = 0,
    this.transactions = const [],
    this.hasMoreTransactions = false,
    this.isOffline = false,
    this.lastSynchronizedAt,
  });

  final Wallet? wallet;
  final int availableDiscounts;
  final List<WalletTransaction> transactions;
  final bool hasMoreTransactions;
  final bool isOffline;
  final DateTime? lastSynchronizedAt;

  Decimal get totalLiters => wallet?.totalLiters() ?? Decimal.zero;

  WalletState copyWith({
    Wallet? wallet,
    int? availableDiscounts,
    List<WalletTransaction>? transactions,
    bool? hasMoreTransactions,
    bool? isOffline,
    DateTime? lastSynchronizedAt,
  }) {
    return WalletState(
      wallet: wallet ?? this.wallet,
      availableDiscounts: availableDiscounts ?? this.availableDiscounts,
      transactions: transactions ?? this.transactions,
      hasMoreTransactions: hasMoreTransactions ?? this.hasMoreTransactions,
      isOffline: isOffline ?? this.isOffline,
      lastSynchronizedAt: lastSynchronizedAt ?? this.lastSynchronizedAt,
    );
  }
}
