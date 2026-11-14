import 'package:decimal/decimal.dart';

class SaleRow {
  const SaleRow({
    required this.saleNumber,
    required this.soldAt,
    required this.document,
    required this.fuelName,
    required this.liters,
    required this.amount,
    required this.unitPrice,
  });

  final String saleNumber;
  final DateTime soldAt;
  final String? document;
  final String fuelName;
  final Decimal liters;
  final Decimal amount;
  final Decimal? unitPrice;
}
