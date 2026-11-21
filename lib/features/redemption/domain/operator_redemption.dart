import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class OperatorRedemption {
  const OperatorRedemption({
    required this.customerName,
    required this.total,
    required this.items,
    required this.completedAt,
  });

  final String customerName;
  final Decimal total;
  final String items;
  final DateTime completedAt;
}
