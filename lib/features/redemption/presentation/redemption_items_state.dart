import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:flutter/foundation.dart';

@immutable
class RedemptionItemsState {
  const RedemptionItemsState({
    this.products = const [],
    this.cart = const RedemptionCart(),
    this.isBusy = false,
    this.errorMessage,
    this.sentId,
  });

  final List<Product> products;
  final RedemptionCart cart;
  final bool isBusy;
  final String? errorMessage;
  final String? sentId;

  RedemptionItemsState copyWith({
    List<Product>? products,
    RedemptionCart? cart,
    bool? isBusy,
    String? errorMessage,
    String? sentId,
  }) {
    return RedemptionItemsState(
      products: products ?? this.products,
      cart: cart ?? this.cart,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage,
      sentId: sentId ?? this.sentId,
    );
  }
}
