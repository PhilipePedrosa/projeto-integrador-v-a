import 'dart:async';

import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/domain/fuel_volume.dart';
import 'package:conecta/core/domain/refueling.dart';
import 'package:conecta/core/domain/transaction_type.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';
import 'package:conecta/features/wallet/domain/wallet_repository.dart';
import 'package:decimal/decimal.dart';

import 'catalog_fakes.dart';

final gasoline = fuel('Gasolina comum', '6.29');
final ethanol = fuel('Etanol', '4.39');
final everyTwoHundredLiters = discountType(gasoline);

final sampleWallet = Wallet(
  points: Decimal.parse('248.50'),
  fuelVolumes: [
    FuelVolume(fuel: gasoline, liters: Decimal.parse('252.80')),
    FuelVolume(fuel: ethanol, liters: Decimal.parse('38.20')),
  ],
  discounts: [
    Discount(
      id: 'discount-1',
      type: everyTwoHundredLiters,
      amount: Decimal.fromInt(20),
      earnedAt: DateTime(2026, 10, 12, 9),
      validUntil: DateTime(2026, 12, 12, 9),
      usedAt: null,
    ),
    Discount(
      id: 'discount-2',
      type: everyTwoHundredLiters,
      amount: Decimal.fromInt(20),
      earnedAt: DateTime(2026, 8, 1, 9),
      validUntil: DateTime(2026, 10, 1, 9),
      usedAt: null,
    ),
  ],
);

WalletTransaction sampleTransaction(
  DateTime occurredAt, {
  TransactionType type = TransactionType.refueling,
  String? points = '38.20',
  String description = 'Gasolina comum, 38,20 L',
}) {
  return WalletTransaction(
    type: type,
    points: points == null ? null : Decimal.parse(points),
    liters: type == TransactionType.refueling ? Decimal.parse('38.20') : null,
    description: description,
    occurredAt: occurredAt,
  );
}

final sampleHistory = [
  sampleTransaction(
    DateTime(2026, 10, 12, 9),
    type: TransactionType.discountEarned,
    points: null,
    description: 'R\$ 20 aos 200 L de gasolina comum',
  ),
  sampleTransaction(
    DateTime(2026, 10, 8, 7, 58),
    type: TransactionType.redemption,
    points: '-80',
    description: 'Lavagem simples',
  ),
  sampleTransaction(DateTime(2026, 10, 6, 12, 20)),
  sampleTransaction(
    DateTime(2025, 12, 28, 18, 5),
    type: TransactionType.discountExpired,
    points: null,
    description: 'R\$ 20 aos 200 L de etanol',
  ),
];

Refueling sampleRefueling(
  DateTime soldAt, {
  Fuel? fuel,
  String liters = '38.20',
  String unitPrice = '6.29',
  String points = '38.20',
}) {
  return Refueling(
    saleNumber: '${soldAt.millisecondsSinceEpoch}',
    soldAt: soldAt,
    fuel: fuel ?? gasoline,
    liters: Decimal.parse(liters),
    amount: Decimal.parse(liters) * Decimal.parse(unitPrice),
    unitPrice: Decimal.parse(unitPrice),
    points: Decimal.parse(points),
    creditedAt: soldAt.add(const Duration(days: 7)),
  );
}

final sampleRefuelings = [
  sampleRefueling(DateTime(2026, 10, 6, 12, 20)),
  sampleRefueling(
    DateTime(2026, 10, 3, 18, 45),
    fuel: ethanol,
    liters: '35.50',
    unitPrice: '4.39',
    points: '28.40',
  ),
  sampleRefueling(
    DateTime(2025, 12, 28, 17, 2),
    liters: '42.00',
    unitPrice: '6.49',
    points: '46.20',
  ),
];

class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository({
    this._stored,
    List<WalletTransaction>? history,
    this.offline = false,
    this.lastSynchronization,
    List<Refueling>? refuelings,
  }) : history = history ?? sampleHistory,
       refuelingList = refuelings ?? sampleRefuelings;

  final _listeners = <MultiStreamController<Wallet?>>[];
  Wallet? _stored;
  List<WalletTransaction> history;
  List<Refueling> refuelingList;
  final requestedRefuelingPages = <int>[];
  bool offline;
  DateTime? lastSynchronization;
  Wallet? remoteWallet;
  List<WalletTransaction>? remoteHistory;
  final requestedPages = <int>[];
  var synchronizations = 0;

  static const pageSize = 50;

  @override
  Stream<Wallet?> watch() {
    return Stream.multi((listener) {
      listener.add(_stored);
      _listeners.add(listener);
    });
  }

  @override
  Future<List<WalletTransaction>> transactions({required int page}) async {
    requestedPages.add(page);

    return history.skip(page * pageSize).take(pageSize).toList();
  }

  @override
  Future<List<Refueling>> refuelings({required int page}) async {
    requestedRefuelingPages.add(page);

    return refuelingList.skip(page * pageSize).take(pageSize).toList();
  }

  @override
  Future<void> synchronize() async {
    synchronizations++;

    if (offline) {
      throw Exception('offline');
    }

    if (remoteHistory case final remote?) {
      history = remote;
    }

    if (remoteWallet case final wallet?) {
      _stored = wallet;

      for (final listener in _listeners) {
        listener.add(wallet);
      }
    }
  }

  @override
  Future<DateTime?> lastSynchronizedAt() async => lastSynchronization;
}
