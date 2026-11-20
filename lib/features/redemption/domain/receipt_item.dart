import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class ReceiptItem {
  const ReceiptItem({
    required this.description,
    required this.quantity,
    required this.points,
  });

  final String description;
  final int quantity;
  final Decimal points;

  bool get isDiscount => points == Decimal.zero;

  Decimal get total => points * Decimal.fromInt(quantity);
}
