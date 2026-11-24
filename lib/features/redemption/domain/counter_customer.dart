import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class CounterCustomer {
  const CounterCustomer({
    required this.name,
    required this.items,
    required this.total,
  });

  final String name;
  final List<ReceiptItem> items;
  final Decimal total;
}
