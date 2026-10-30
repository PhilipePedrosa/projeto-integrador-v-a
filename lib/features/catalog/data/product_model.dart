import 'package:conecta/core/domain/product.dart';
import 'package:decimal/decimal.dart';

class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.price,
    required this.pointsCost,
    required this.deleted,
  });

  factory ProductModel.fromJson(Map<String, Object?> json) {
    return ProductModel(
      id: json['id']! as String,
      name: json['name']! as String,
      imagePath: json['image_path']! as String,
      price: Decimal.parse('${json['price']}'),
      pointsCost: Decimal.parse('${json['points_cost']}'),
      deleted: json['deleted_at'] != null,
    );
  }

  final String id;
  final String name;
  final String imagePath;
  final Decimal price;
  final Decimal pointsCost;
  final bool deleted;

  Product toEntity(String imageUrl) {
    return Product(
      id: id,
      name: name,
      imageUrl: imageUrl,
      price: price,
      pointsCost: pointsCost,
    );
  }
}
