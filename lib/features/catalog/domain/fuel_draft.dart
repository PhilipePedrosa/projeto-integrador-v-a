import 'package:decimal/decimal.dart';

class FuelDraft {
  const FuelDraft({
    required this.name,
    required this.pricePerLiter,
    required this.pointsPerLiter,
    this.id,
  });

  final String? id;
  final String name;
  final Decimal pricePerLiter;
  final Decimal pointsPerLiter;

  FuelDraft withName(String name) {
    return FuelDraft(
      id: id,
      name: name,
      pricePerLiter: pricePerLiter,
      pointsPerLiter: pointsPerLiter,
    );
  }
}
