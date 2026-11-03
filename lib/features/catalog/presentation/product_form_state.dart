import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:flutter/foundation.dart';

@immutable
class ProductFormState {
  const ProductFormState({
    required this.editing,
    this.name = '',
    this.price = '',
    this.points = '',
    this.image,
    this.imageUrl,
    this.nameError,
    this.imageError,
    this.priceError,
    this.pointsError,
    this.errorMessage,
    this.isBusy = false,
    this.done = false,
  });

  final bool editing;
  final String name;
  final String price;
  final String points;
  final PickedImage? image;
  final String? imageUrl;
  final String? nameError;
  final String? imageError;
  final String? priceError;
  final String? pointsError;
  final String? errorMessage;
  final bool isBusy;
  final bool done;

  ProductFormState copyWith({
    String? name,
    String? price,
    String? points,
    PickedImage? image,
    String? nameError,
    String? imageError,
    String? priceError,
    String? pointsError,
    String? errorMessage,
    bool? isBusy,
    bool? done,
  }) {
    return ProductFormState(
      editing: editing,
      name: name ?? this.name,
      price: price ?? this.price,
      points: points ?? this.points,
      image: image ?? this.image,
      imageUrl: imageUrl,
      nameError: nameError,
      imageError: imageError,
      priceError: priceError,
      pointsError: pointsError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      done: done ?? this.done,
    );
  }
}
