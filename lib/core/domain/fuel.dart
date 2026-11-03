import 'package:decimal/decimal.dart';

class Fuel {
  const Fuel({
    required this.id,
    required this.name,
    required this.pricePerLiter,
    required this.pointsPerLiter,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final Decimal pricePerLiter;
  final Decimal pointsPerLiter;
  final DateTime updatedAt;
}
