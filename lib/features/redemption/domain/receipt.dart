import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class Receipt {
  const Receipt({
    required this.number,
    required this.completedAt,
    required this.customerName,
    required this.operatorName,
    required this.items,
    required this.total,
  });

  final int number;
  final DateTime completedAt;
  final String customerName;
  final String operatorName;
  final List<ReceiptItem> items;
  final Decimal total;
}
