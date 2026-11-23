import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

enum ActivityKind { refueling, redemption }

@immutable
class ActivityEntry {
  const ActivityEntry({
    required this.occurredAt,
    required this.kind,
    required this.customer,
    required this.points,
    this.operator,
    this.items,
    this.fuel,
    this.liters,
  });

  final DateTime occurredAt;
  final ActivityKind kind;
  final String customer;
  final String? operator;
  final String? items;
  final String? fuel;
  final Decimal? liters;
  final Decimal points;
}
