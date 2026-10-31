import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';
import 'package:decimal/decimal.dart';

class ManageCatalog {
  const ManageCatalog(this._repository);

  final CatalogRepository _repository;

  Future<void> saveFuel(FuelDraft draft) async {
    final name = draft.name.trim();

    if (name.isEmpty) {
      throw const InvalidFuelField(FuelField.name);
    }

    if (draft.pricePerLiter <= Decimal.zero) {
      throw const InvalidFuelField(FuelField.pricePerLiter);
    }

    if (draft.pointsPerLiter < Decimal.zero) {
      throw const InvalidFuelField(FuelField.pointsPerLiter);
    }

    await _repository.saveFuel(draft.withName(name));
  }

  Future<void> deleteFuel(String id) => _repository.deleteFuel(id);

  Future<void> saveProduct(ProductDraft draft, PickedImage? image) async {
    final name = draft.name.trim();
    final invalid = switch (draft) {
      _ when name.isEmpty => ProductField.name,
      ProductDraft(id: null) when image == null => ProductField.image,
      _ when draft.price <= Decimal.zero => ProductField.price,
      _ when draft.pointsCost <= Decimal.zero => ProductField.pointsCost,
      _ => null,
    };

    if (invalid != null) {
      throw InvalidProductField(invalid);
    }

    await _repository.saveProduct(draft.withName(name), image);
  }

  Future<void> deleteProduct(String id) => _repository.deleteProduct(id);

  Future<void> saveDiscountType(DiscountTypeDraft draft) async {
    final invalid = switch (draft) {
      DiscountTypeDraft(fuelId: null) => DiscountField.fuel,
      _ when draft.amount <= Decimal.zero => DiscountField.amount,
      _ when draft.milestoneLiters <= Decimal.zero =>
        DiscountField.milestoneLiters,
      _ when draft.validityDays <= 0 => DiscountField.validityDays,
      _ => null,
    };

    if (invalid != null) {
      throw InvalidDiscountField(invalid);
    }

    await _repository.saveDiscountType(draft);
  }

  Future<void> deleteDiscountType(String id) {
    return _repository.deleteDiscountType(id);
  }
}
