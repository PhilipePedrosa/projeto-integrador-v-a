import 'package:conecta/core/domain/product.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

@immutable
class RedemptionCart {
  const RedemptionCart({this._products = const {}, this.discounts = const []});

  final Map<String, (Product, int)> _products;
  final List<CustomerDiscount> discounts;

  Iterable<(Product, int)> get products => _products.values;

  bool get isEmpty => _products.isEmpty && discounts.isEmpty;

  Decimal get total => products.fold(
    Decimal.zero,
    (sum, item) => sum + item.$1.pointsCost * Decimal.fromInt(item.$2),
  );

  bool exceeds(Decimal points) => total > points;

  int quantityOf(Product product) => _products[product.id]?.$2 ?? 0;

  RedemptionCart withQuantity(Product product, int quantity) {
    return RedemptionCart(
      products: {
        for (final entry in _products.entries)
          if (entry.key != product.id) entry.key: entry.value,
        if (quantity > 0) product.id: (product, quantity),
      },
      discounts: discounts,
    );
  }

  RedemptionCart toggle(CustomerDiscount discount) {
    return RedemptionCart(
      products: _products,
      discounts: discounts.contains(discount)
          ? [
              for (final chosen in discounts)
                if (chosen != discount) chosen,
            ]
          : [...discounts, discount],
    );
  }
}
