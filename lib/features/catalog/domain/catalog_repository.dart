import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';

abstract interface class CatalogRepository {
  Stream<List<Fuel>> fuels();

  Future<void> saveFuel(FuelDraft draft);

  Future<void> deleteFuel(String id);

  Stream<List<Product>> products();

  Future<void> saveProduct(ProductDraft draft, PickedImage? image);

  Future<void> deleteProduct(String id);

  Stream<List<DiscountType>> discountTypes();

  Future<void> saveDiscountType(DiscountTypeDraft draft);

  Future<void> deleteDiscountType(String id);
}
