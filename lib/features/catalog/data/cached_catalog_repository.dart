import 'dart:async';

import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:conecta/features/catalog/data/catalog_remote_data_source.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';

class CachedCatalogRepository implements CatalogRepository {
  const CachedCatalogRepository(this._remote, this._local, this._synchronizer);

  final CatalogRemoteDataSource _remote;
  final CatalogLocalDataSource _local;
  final Synchronizer _synchronizer;

  @override
  Stream<List<Fuel>> fuels() {
    unawaited(_refresh(CatalogLocalDataSource.fuelsTable));

    return _local.fuels().map(
      (fuels) => [for (final fuel in fuels) fuel.toEntity()],
    );
  }

  @override
  Future<void> saveFuel(FuelDraft draft) async {
    await _remote.saveFuel(draft);
    await _refresh(CatalogLocalDataSource.fuelsTable);
  }

  @override
  Future<void> deleteFuel(String id) async {
    await _remote.deleteFuel(id);
    await _refresh(CatalogLocalDataSource.fuelsTable);
  }

  @override
  Stream<List<Product>> products() {
    unawaited(_refresh(CatalogLocalDataSource.productsTable));

    return _local.products().map(
      (products) => [
        for (final product in products)
          product.toEntity(_remote.imageUrl(product.imagePath)),
      ],
    );
  }

  @override
  Future<void> saveProduct(ProductDraft draft, PickedImage? image) async {
    final imagePath = image == null ? null : await _remote.uploadImage(image);

    await _remote.saveProduct(draft, imagePath: imagePath);
    await _refresh(CatalogLocalDataSource.productsTable);
  }

  @override
  Future<void> deleteProduct(String id) async {
    await _remote.deleteProduct(id);
    await _refresh(CatalogLocalDataSource.productsTable);
  }

  @override
  Stream<List<DiscountType>> discountTypes() {
    unawaited(_refreshDiscountTypes());

    return _local.discountTypes().map(
      (types) => [for (final type in types) type.toEntity()],
    );
  }

  @override
  Future<void> saveDiscountType(DiscountTypeDraft draft) async {
    await _remote.saveDiscountType(draft);
    await _refreshDiscountTypes();
  }

  @override
  Future<void> deleteDiscountType(String id) async {
    await _remote.deleteDiscountType(id);
    await _refreshDiscountTypes();
  }

  Future<void> _refreshDiscountTypes() async {
    await _refresh(CatalogLocalDataSource.fuelsTable);
    await _refresh(CatalogLocalDataSource.discountTypesTable);
  }

  Future<void> _refresh(String table) async {
    try {
      await _synchronizer.sync(table, _remote);
    } on Exception {
      return;
    }
  }
}
