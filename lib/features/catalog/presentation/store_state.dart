import 'package:conecta/core/domain/product.dart';
import 'package:flutter/foundation.dart';

@immutable
class StoreState {
  const StoreState({this.products});

  final List<Product>? products;
}
