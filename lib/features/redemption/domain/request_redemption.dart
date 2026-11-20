import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';

class RequestRedemption {
  const RequestRedemption(this._repository);

  final RedemptionRepository _repository;

  Future<String> send(
    RedemptionOperator operator,
    String token,
    RedemptionCart cart,
  ) {
    return _repository.requestRedemption(operator, token, cart);
  }

  Future<void> cancel(RedemptionOperator operator, String id) {
    return _repository.cancelRedemption(operator, id);
  }

  Stream<RedemptionOutcome> watch(String id) => _repository.watchRedemption(id);
}
