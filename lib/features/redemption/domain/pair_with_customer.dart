import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';

class PairWithCustomer {
  const PairWithCustomer(this._repository);

  final RedemptionRepository _repository;

  Future<void> pair(RedemptionOperator operator, String token) {
    return _repository.pairPresence(operator, token);
  }

  Stream<PresencePairing?> watch(String token) {
    return _repository.watchPresence(token);
  }

  Future<void> touch(RedemptionOperator operator, String token) {
    return _repository.touchPairing(operator, token);
  }

  Future<void> unpair(RedemptionOperator operator, String token) {
    return _repository.unpairPresence(operator, token);
  }
}
