import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:flutter/foundation.dart';

@immutable
class NearbyCustomer {
  const NearbyCustomer({
    required this.token,
    required this.name,
    required this.discounts,
    required this.signal,
  });

  final String token;
  final String name;
  final List<CustomerDiscount> discounts;
  final double signal;
}
