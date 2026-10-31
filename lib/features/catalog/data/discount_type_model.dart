import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/features/catalog/data/fuel_model.dart';
import 'package:decimal/decimal.dart';

class DiscountTypeModel {
  const DiscountTypeModel({
    required this.id,
    required this.fuel,
    required this.amount,
    required this.milestoneLiters,
    required this.validityDays,
    required this.nonCumulative,
  });

  factory DiscountTypeModel.fromJson(
    Map<String, Object?> json,
    FuelModel fuel,
  ) {
    return DiscountTypeModel(
      id: json['id']! as String,
      fuel: fuel,
      amount: Decimal.parse('${json['amount']}'),
      milestoneLiters: Decimal.parse('${json['milestone_liters']}'),
      validityDays: json['validity_days']! as int,
      nonCumulative: json['non_cumulative']! as bool,
    );
  }

  final String id;
  final FuelModel fuel;
  final Decimal amount;
  final Decimal milestoneLiters;
  final int validityDays;
  final bool nonCumulative;

  DiscountType toEntity() {
    return DiscountType(
      id: id,
      fuel: fuel.toEntity(),
      amount: amount,
      milestoneLiters: milestoneLiters,
      validityDays: validityDays,
      nonCumulative: nonCumulative,
    );
  }
}
