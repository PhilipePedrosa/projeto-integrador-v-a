import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';

class FollowPairing {
  const FollowPairing(this._repository);

  final RedemptionRepository _repository;

  Stream<PresencePairing?> watch(String token) {
    return _repository.watchPresence(token);
  }

  Future<void> acknowledge() => _repository.acknowledgePairing();

  Future<void> release() => _repository.releasePairing();

  Future<void> touch() => _repository.touchPresence();
}
