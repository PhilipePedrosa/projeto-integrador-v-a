import 'package:decimal/decimal.dart';

class ProductDraft {
  const ProductDraft({
    required this.name,
    required this.price,
    required this.pointsCost,
    this.id,
  });

  final String? id;
  final String name;
  final Decimal price;
  final Decimal pointsCost;

  ProductDraft withName(String name) {
    return ProductDraft(
      id: id,
      name: name,
      price: price,
      pointsCost: pointsCost,
    );
  }
}
