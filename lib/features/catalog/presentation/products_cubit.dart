import 'dart:async';

import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProductsCubit extends Cubit<List<Product>?> {
  ProductsCubit({required this._getProducts}) : super(null);

  final GetProducts _getProducts;
  StreamSubscription<List<Product>>? _subscription;

  void load() {
    _subscription = _getProducts.execute().listen(emit);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();

    return super.close();
  }
}
