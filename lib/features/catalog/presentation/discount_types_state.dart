import 'package:conecta/core/domain/discount_type.dart';
import 'package:flutter/foundation.dart';

@immutable
class DiscountTypesState {
  const DiscountTypesState({this.discountTypes});

  final List<DiscountType>? discountTypes;
}
