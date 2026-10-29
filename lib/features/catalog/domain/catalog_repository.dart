import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';

abstract interface class CatalogRepository {
  Stream<List<Fuel>> fuels();

  Future<void> saveFuel(FuelDraft draft);

  Future<void> deleteFuel(String id);
}
