import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class IncomingRedemption {
  const IncomingRedemption({
    required this.id,
    required this.operatorName,
    required this.items,
    required this.total,
    required this.balance,
  });

  final String id;
  final String operatorName;
  final List<ReceiptItem> items;
  final Decimal total;
  final Decimal balance;

  Decimal get balanceAfter => balance - total;
}
