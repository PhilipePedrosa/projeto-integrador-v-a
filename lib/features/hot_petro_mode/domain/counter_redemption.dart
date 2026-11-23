import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class CounterRedemption {
  const CounterRedemption({
    required this.completedAt,
    required this.customerName,
    required this.points,
    required this.operatorName,
  });

  final DateTime completedAt;
  final String customerName;
  final Decimal points;
  final String operatorName;
}
