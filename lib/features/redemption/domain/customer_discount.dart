import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class CustomerDiscount {
  const CustomerDiscount({
    required this.id,
    required this.amount,
    required this.fuelName,
    required this.validUntil,
  });

  final String id;
  final Decimal amount;
  final String fuelName;
  final DateTime validUntil;

  @override
  bool operator ==(Object other) => other is CustomerDiscount && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
