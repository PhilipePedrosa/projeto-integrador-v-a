import 'package:conecta/core/domain/fuel.dart';
import 'package:decimal/decimal.dart';

class DiscountType {
  const DiscountType({
    required this.id,
    required this.fuel,
    required this.amount,
    required this.milestoneLiters,
    required this.validityDays,
    required this.nonCumulative,
  });

  final String id;
  final Fuel fuel;
  final Decimal amount;
  final Decimal milestoneLiters;
  final int validityDays;
  final bool nonCumulative;

  Decimal litersToNext(Decimal liters) {
    return milestoneLiters - liters % milestoneLiters;
  }
}
