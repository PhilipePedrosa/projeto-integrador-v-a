import 'package:conecta/core/domain/fuel.dart';
import 'package:decimal/decimal.dart';

class FuelVolume {
  const FuelVolume({required this.fuel, required this.liters});

  final Fuel fuel;
  final Decimal liters;
}
