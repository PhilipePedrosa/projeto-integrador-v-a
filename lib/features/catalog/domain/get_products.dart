import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';

class GetProducts {
  const GetProducts(this._repository);

  final CatalogRepository _repository;

  Stream<List<Product>> execute() => _repository.products();
}
