import 'package:flutter/foundation.dart';

@immutable
class FuelFormState {
  const FuelFormState({
    required this.editing,
    this.name = '',
    this.price = '',
    this.points = '',
    this.nameError,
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
  final String? nameError;
  final String? priceError;
  final String? pointsError;
  final String? errorMessage;
  final bool isBusy;
  final bool done;

  FuelFormState copyWith({
    String? name,
    String? price,
    String? points,
    String? nameError,
    String? priceError,
    String? pointsError,
    String? errorMessage,
    bool? isBusy,
    bool? done,
  }) {
    return FuelFormState(
      editing: editing,
      name: name ?? this.name,
      price: price ?? this.price,
      points: points ?? this.points,
      nameError: nameError,
      priceError: priceError,
      pointsError: pointsError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      done: done ?? this.done,
    );
  }
}
