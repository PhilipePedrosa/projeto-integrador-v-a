import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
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
}
