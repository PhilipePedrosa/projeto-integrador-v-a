import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:flutter/foundation.dart';

@immutable
class CounterCustomer {
  const CounterCustomer({required this.name, required this.discounts});

  final String name;
  final List<CustomerDiscount> discounts;
}
