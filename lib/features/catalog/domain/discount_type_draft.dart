import 'package:decimal/decimal.dart';

class DiscountTypeDraft {
  const DiscountTypeDraft({
    required this.fuelId,
    required this.amount,
    required this.milestoneLiters,
    required this.validityDays,
    required this.nonCumulative,
    this.id,
  });

  final String? id;
  final String? fuelId;
  final Decimal amount;
  final Decimal milestoneLiters;
  final int validityDays;
  final bool nonCumulative;
}
