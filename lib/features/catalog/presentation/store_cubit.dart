import 'dart:async';

import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StoreCubit extends Cubit<StoreState> {
  StoreCubit({required this._getProducts}) : super(const StoreState());

  final GetProducts _getProducts;
  StreamSubscription<List<Product>>? _subscription;

  void load() {
    _subscription = _getProducts.execute().listen(
      (products) => emit(StoreState(products: products)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();

    return super.close();
  }
}
