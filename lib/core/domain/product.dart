import 'package:decimal/decimal.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.pointsCost,
  });

  final String id;
  final String name;
  final String imageUrl;
  final Decimal price;
  final Decimal pointsCost;
}
