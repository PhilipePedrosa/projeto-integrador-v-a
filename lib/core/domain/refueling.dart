import 'package:conecta/core/domain/fuel.dart';
import 'package:decimal/decimal.dart';

class Refueling {
  const Refueling({
    required this.saleNumber,
    required this.soldAt,
    required this.fuel,
    required this.liters,
    required this.amount,
    required this.unitPrice,
    required this.points,
    required this.creditedAt,
  });

  final String saleNumber;
  final DateTime soldAt;
  final Fuel fuel;
  final Decimal liters;
  final Decimal amount;
  final Decimal unitPrice;
  final Decimal? points;
  final DateTime? creditedAt;
}
