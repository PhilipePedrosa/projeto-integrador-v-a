import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class Presence {
  const Presence({
    required this.token,
    required this.customerName,
    required this.points,
  });

  final String token;
  final String customerName;
  final Decimal points;
}
