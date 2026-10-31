enum FuelField { name, pricePerLiter, pointsPerLiter }

class InvalidFuelField implements Exception {
  const InvalidFuelField(this.field);

  final FuelField field;
}

class DuplicatedFuelName implements Exception {
  const DuplicatedFuelName();
}

enum ProductField { name, image, price, pointsCost }

class InvalidProductField implements Exception {
  const InvalidProductField(this.field);

  final ProductField field;
}

enum DiscountField { fuel, amount, milestoneLiters, validityDays }

class InvalidDiscountField implements Exception {
  const InvalidDiscountField(this.field);

  final DiscountField field;
}
