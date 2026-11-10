import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/domain/fuel_volume.dart';
import 'package:decimal/decimal.dart';

class Wallet {
  const Wallet({
    required this.points,
    required this.fuelVolumes,
    required this.discounts,
  });

  final Decimal points;
  final List<FuelVolume> fuelVolumes;
  final List<Discount> discounts;

  Decimal totalLiters() {
    return fuelVolumes.fold(
      Decimal.zero,
      (total, volume) => total + volume.liters,
    );
  }

  Decimal litersOf(Fuel fuel) {
    return fuelVolumes
        .where((volume) => volume.fuel.id == fuel.id)
        .fold(Decimal.zero, (total, volume) => total + volume.liters);
  }

  List<Discount> availableDiscounts(DateTime now) {
    return discounts.where((discount) => discount.isAvailable(now)).toList();
  }
}
