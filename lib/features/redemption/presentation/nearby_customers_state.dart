import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:flutter/foundation.dart';

@immutable
class NearbyCustomersState {
  const NearbyCustomersState({
    this.customers = const [],
    this.bluetoothOff = false,
  });

  final List<NearbyCustomer> customers;
  final bool bluetoothOff;
}
