import 'package:conecta/core/domain/refueling.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

enum WalletSegment { history, refuelings }

@immutable
class WalletState {
  const WalletState({
    this.wallet,
    this.availableDiscounts = 0,
    this.transactions = const [],
    this.hasMoreTransactions = false,
    this.isOffline = false,
    this.lastSynchronizedAt,
    this.segment = WalletSegment.history,
    this.refuelings = const [],
    this.hasMoreRefuelings = false,
  });

  final Wallet? wallet;
  final int availableDiscounts;
  final List<WalletTransaction> transactions;
  final bool hasMoreTransactions;
  final bool isOffline;
  final DateTime? lastSynchronizedAt;
  final WalletSegment segment;
  final List<Refueling> refuelings;
  final bool hasMoreRefuelings;

  Decimal get totalLiters => wallet?.totalLiters() ?? Decimal.zero;

  WalletState copyWith({
    Wallet? wallet,
    int? availableDiscounts,
    List<WalletTransaction>? transactions,
    bool? hasMoreTransactions,
    bool? isOffline,
    DateTime? lastSynchronizedAt,
    WalletSegment? segment,
    List<Refueling>? refuelings,
    bool? hasMoreRefuelings,
  }) {
    return WalletState(
      wallet: wallet ?? this.wallet,
      availableDiscounts: availableDiscounts ?? this.availableDiscounts,
      transactions: transactions ?? this.transactions,
      hasMoreTransactions: hasMoreTransactions ?? this.hasMoreTransactions,
      isOffline: isOffline ?? this.isOffline,
      lastSynchronizedAt: lastSynchronizedAt ?? this.lastSynchronizedAt,
      segment: segment ?? this.segment,
      refuelings: refuelings ?? this.refuelings,
      hasMoreRefuelings: hasMoreRefuelings ?? this.hasMoreRefuelings,
    );
  }
}
