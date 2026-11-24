import 'dart:async';

import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_state.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/wallet/domain/wallet_repository.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StoreCubit extends Cubit<StoreState> {
  StoreCubit({
    required this._getProducts,
    required this._getDiscountTypes,
    required this._walletRepository,
    this._now = DateTime.now,
  }) : super(const StoreState());

  final GetProducts _getProducts;
  final GetDiscountTypes _getDiscountTypes;
  final WalletRepository _walletRepository;
  final DateTime Function() _now;
  final _subscriptions = <StreamSubscription<Object?>>[];
  Wallet? _wallet;
  List<DiscountType> _types = const [];

  void load() {
    _subscriptions
      ..add(
        _getProducts.execute().listen(
          (products) => emit(state.copyWith(products: products)),
        ),
      )
      ..add(
        _getDiscountTypes.execute().listen((types) {
          _types = types;
          _showDiscounts();
        }),
      )
      ..add(
        _walletRepository.watch().listen((wallet) {
          _wallet = wallet;
          _showDiscounts();
        }),
      );
    unawaited(_refreshWallet());
  }

  Future<void> _refreshWallet() async {
    try {
      await _walletRepository.synchronize();
    } on Exception {
      return;
    }
  }

  void _showDiscounts() {
    final wallet = _wallet;

    emit(
      state.copyWith(
        points: wallet?.points,
        availableDiscounts: wallet?.availableDiscounts(_now()) ?? const [],
        progress: [
          for (final type in _types)
            _progress(type, wallet?.litersOf(type.fuel) ?? Decimal.zero),
        ],
      ),
    );
  }

  void changeQuantity(Product product, int change) {
    final order = state.order;

    emit(
      state.copyWith(
        order: order.withQuantity(product, order.quantityOf(product) + change),
      ),
    );
  }

  void toggle(Discount discount) {
    emit(
      state.copyWith(
        order: state.order.toggle(
          CustomerDiscount(
            id: discount.id,
            amount: discount.amount,
            fuelName: discount.type.fuel.name,
            validUntil: discount.validUntil,
          ),
        ),
      ),
    );
  }

  void clearOrder() => emit(state.copyWith(order: const RedemptionCart()));

  static DiscountProgress _progress(DiscountType type, Decimal liters) {
    final litersToNext = type.litersToNext(liters);
    final reached = type.milestoneLiters - litersToNext;

    return (
      type: type,
      litersToNext: litersToNext,
      fraction: reached.toDouble() / type.milestoneLiters.toDouble(),
    );
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }

    return super.close();
  }
}
