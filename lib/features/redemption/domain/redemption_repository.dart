import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';

abstract interface class RedemptionRepository {
  Future<Presence> publishPresence();

  Future<void> withdrawPresence();

  Future<CounterCustomer?> identifyPresence(String token);

  Future<String> requestRedemption(
    RedemptionOperator operator,
    String token,
    RedemptionCart cart,
  );

  Future<void> cancelRedemption(RedemptionOperator operator, String id);

  Stream<RedemptionOutcome> watchRedemption(String id);
}
