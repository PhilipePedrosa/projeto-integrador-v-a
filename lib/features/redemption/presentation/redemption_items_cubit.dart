import 'dart:async';

import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/redemption_items_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/redemption_items_state.dart';

class RedemptionItemsCubit extends Cubit<RedemptionItemsState> {
  RedemptionItemsCubit({
    required this._getProducts,
    required this._requestRedemption,
    required this._operator,
    required this._customer,
  }) : super(const RedemptionItemsState());

  static const customerGone =
      'O cliente saiu da tela de resgate. Peça para ele tocar em Resgatar '
      'pontos de novo.';
  static const sendFailed = 'Não foi possível enviar. Tente de novo.';

  final GetProducts _getProducts;
  final RequestRedemption _requestRedemption;
  final RedemptionOperator _operator;
  final NearbyCustomer _customer;
  StreamSubscription<List<Product>>? _products;

  void load() {
    _products = _getProducts.execute().listen(
      (products) => emit(state.copyWith(products: products)),
    );
  }

  void changeQuantity(Product product, int change) {
    final cart = state.cart;

    emit(
      state.copyWith(
        cart: cart.withQuantity(product, cart.quantityOf(product) + change),
      ),
    );
  }

  void toggle(CustomerDiscount discount) {
    emit(state.copyWith(cart: state.cart.toggle(discount)));
  }

  Future<void> send() async {
    emit(state.copyWith(isBusy: true));

    try {
      final id = await _requestRedemption.send(
        _operator,
        _customer.token,
        state.cart,
      );

      emit(state.copyWith(isBusy: false, sentId: id));
    } on CustomerGone {
      emit(state.copyWith(isBusy: false, errorMessage: customerGone));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: sendFailed));
    }
  }

  @override
  Future<void> close() async {
    await _products?.cancel();

    return super.close();
  }
}
