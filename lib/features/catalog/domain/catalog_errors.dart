enum FuelField { name, pricePerLiter, pointsPerLiter }

class InvalidFuelField implements Exception {
  const InvalidFuelField(this.field);

  final FuelField field;
}

class DuplicatedFuelName implements Exception {
  const DuplicatedFuelName();
}
