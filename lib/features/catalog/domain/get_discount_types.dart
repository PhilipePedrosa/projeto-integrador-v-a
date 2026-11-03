import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';

class GetDiscountTypes {
  const GetDiscountTypes(this._repository);

  final CatalogRepository _repository;

  Stream<List<DiscountType>> execute() => _repository.discountTypes();
}
