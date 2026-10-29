import 'dart:async';

import 'dart:typed_data';

import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';
import 'package:conecta/features/catalog/domain/product_image_picker.dart';
import 'package:decimal/decimal.dart';

Fuel fuel(
  String name,
  String price, {
  String points = '1.00',
  DateTime? updatedAt,
}) {
  return Fuel(
    id: 'id-$name',
    name: name,
    pricePerLiter: Decimal.parse(price),
    pointsPerLiter: Decimal.parse(points),
    updatedAt: updatedAt ?? DateTime(2026, 10, 27, 9, 10),
  );
}

Product product(String name, String pointsCost, {String price = '30.00'}) {
  return Product(
    id: 'id-$name',
    name: name,
    imageUrl: 'https://station.test/products/$name.jpg',
    price: Decimal.parse(price),
    pointsCost: Decimal.parse(pointsCost),
  );
}

final pickedImage = PickedImage(bytes: Uint8List(4), extension: 'jpg');

class FakeProductImagePicker implements ProductImagePicker {
  FakeProductImagePicker([this.image]);

  final PickedImage? image;

  @override
  Future<PickedImage?> pick() async => image;
}

class FakeCatalogRepository implements CatalogRepository {
  FakeCatalogRepository([
    this._latest = const [],
    this._latestProducts = const [],
  ]);

  final _changes = StreamController<List<Fuel>>.broadcast();
  List<Fuel> _latest;
  final savedFuels = <FuelDraft>[];
  final deletedFuels = <String>[];
  Exception? failure;
  final _productChanges = StreamController<List<Product>>.broadcast();
  List<Product> _latestProducts;
  final savedProducts = <(ProductDraft, PickedImage?)>[];
  final deletedProducts = <String>[];

  @override
  Stream<List<Product>> products() async* {
    yield _latestProducts;
    yield* _productChanges.stream;
  }

  @override
  Future<void> saveProduct(ProductDraft draft, PickedImage? image) async {
    if (failure case final failure?) {
      throw failure;
    }

    savedProducts.add((draft, image));
    _publishProducts([
      for (final product in _latestProducts)
        if (product.id != draft.id) product,
      Product(
        id: draft.id ?? 'id-${draft.name}',
        name: draft.name,
        imageUrl: 'https://station.test/products/${draft.name}.jpg',
        price: draft.price,
        pointsCost: draft.pointsCost,
      ),
    ]);
  }

  @override
  Future<void> deleteProduct(String id) async {
    if (failure case final failure?) {
      throw failure;
    }

    deletedProducts.add(id);
    _publishProducts([
      for (final product in _latestProducts)
        if (product.id != id) product,
    ]);
  }

  void _publishProducts(List<Product> products) {
    _latestProducts = products;
    _productChanges.add(products);
  }

  void publish(List<Fuel> fuels) {
    _latest = fuels;
    _changes.add(fuels);
  }

  @override
  Stream<List<Fuel>> fuels() async* {
    yield _latest;
    yield* _changes.stream;
  }

  @override
  Future<void> saveFuel(FuelDraft draft) async {
    if (failure case final failure?) {
      throw failure;
    }

    savedFuels.add(draft);
    publish([
      for (final fuel in _latest)
        if (fuel.id != draft.id) fuel,
      Fuel(
        id: draft.id ?? 'id-${draft.name}',
        name: draft.name,
        pricePerLiter: draft.pricePerLiter,
        pointsPerLiter: draft.pointsPerLiter,
        updatedAt: DateTime(2026, 10, 28, 19, 30),
      ),
    ]);
  }

  @override
  Future<void> deleteFuel(String id) async {
    if (failure case final failure?) {
      throw failure;
    }

    deletedFuels.add(id);
    publish([
      for (final fuel in _latest)
        if (fuel.id != id) fuel,
    ]);
  }
}
