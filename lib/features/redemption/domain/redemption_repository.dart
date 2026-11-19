import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/presence.dart';

abstract interface class RedemptionRepository {
  Future<Presence> publishPresence();

  Future<void> withdrawPresence();

  Future<CounterCustomer?> identifyPresence(String token);
}
