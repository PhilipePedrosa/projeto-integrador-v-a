import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/counter_customer.dart';
import 'package:conecta/features/redemption/domain/incoming_redemption.dart';
import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/receipt.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';

abstract interface class RedemptionRepository {
  Future<Presence> publishPresence(RedemptionCart order);

  Future<void> withdrawPresence();

  Future<CounterCustomer?> identifyPresence(String token);

  Future<void> pairPresence(RedemptionOperator operator, String token);

  Future<void> unpairPresence(RedemptionOperator operator, String token);

  Future<void> touchPairing(RedemptionOperator operator, String token);

  Future<void> acknowledgePairing();

  Future<void> releasePairing();

  Future<void> touchPresence();

  Stream<PresencePairing?> watchPresence(String token);

  Future<String> requestRedemption(RedemptionOperator operator, String token);

  Future<void> cancelRedemption(RedemptionOperator operator, String id);

  Stream<RedemptionOutcome> watchRedemption(String id);

  Stream<String> watchIncoming();

  Future<IncomingRedemption> incomingRedemption(String id);

  Future<ConfirmationResult> confirmRedemption(String id);

  Future<void> refuseRedemption(String id);

  Future<Receipt> receipt(String id);

  Future<List<OperatorRedemption>> myRedemptionsToday();
}
