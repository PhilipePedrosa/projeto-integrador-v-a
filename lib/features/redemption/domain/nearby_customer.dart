import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class NearbyCustomer {
  const NearbyCustomer({
    required this.token,
    required this.name,
    required this.items,
    required this.total,
    required this.signal,
  });

  final String token;
  final String name;
  final List<ReceiptItem> items;
  final Decimal total;
  final double signal;
}
