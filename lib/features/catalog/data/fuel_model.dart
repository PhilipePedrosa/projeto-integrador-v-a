import 'package:conecta/core/domain/fuel.dart';
import 'package:decimal/decimal.dart';

class FuelModel {
  const FuelModel({
    required this.id,
    required this.name,
    required this.pricePerLiter,
    required this.pointsPerLiter,
    required this.deleted,
    required this.updatedAt,
  });

  factory FuelModel.fromJson(Map<String, Object?> json) {
    return FuelModel(
      id: json['id']! as String,
      name: json['name']! as String,
      pricePerLiter: Decimal.parse('${json['price_per_liter']}'),
      pointsPerLiter: Decimal.parse('${json['points_per_liter']}'),
      deleted: json['deleted_at'] != null,
      updatedAt: DateTime.parse(json['updated_at']! as String),
    );
  }

  final String id;
  final String name;
  final Decimal pricePerLiter;
  final Decimal pointsPerLiter;
  final bool deleted;
  final DateTime updatedAt;

  Fuel toEntity() {
    return Fuel(
      id: id,
      name: name,
      pricePerLiter: pricePerLiter,
      pointsPerLiter: pointsPerLiter,
      updatedAt: updatedAt,
    );
  }
}
