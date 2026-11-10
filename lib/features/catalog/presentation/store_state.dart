import 'package:conecta/core/domain/discount.dart';
import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

typedef DiscountProgress = ({
  DiscountType type,
  Decimal litersToNext,
  double fraction,
});

@immutable
class StoreState {
  const StoreState({
    this.products,
    this.points,
    this.availableDiscounts = const [],
    this.progress = const [],
  });

  final List<Product>? products;
  final Decimal? points;
  final List<Discount> availableDiscounts;
  final List<DiscountProgress> progress;

  StoreState copyWith({
    List<Product>? products,
    Decimal? points,
    List<Discount>? availableDiscounts,
    List<DiscountProgress>? progress,
  }) {
    return StoreState(
      products: products ?? this.products,
      points: points ?? this.points,
      availableDiscounts: availableDiscounts ?? this.availableDiscounts,
      progress: progress ?? this.progress,
    );
  }
}
