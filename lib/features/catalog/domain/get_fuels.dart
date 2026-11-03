import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';

class GetFuels {
  const GetFuels(this._repository);

  final CatalogRepository _repository;

  Stream<List<Fuel>> execute() => _repository.fuels();
}
