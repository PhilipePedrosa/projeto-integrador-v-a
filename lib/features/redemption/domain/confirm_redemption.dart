import 'package:conecta/features/access/domain/biometric_authenticator.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/incoming_redemption.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';

class ConfirmRedemption {
  const ConfirmRedemption(this._repository, this._biometrics);

  final RedemptionRepository _repository;
  final BiometricAuthenticator _biometrics;

  Stream<String> incoming() => _repository.watchIncoming();

  Stream<RedemptionOutcome> watch(String id) => _repository.watchRedemption(id);

  Future<IncomingRedemption> details(String id) {
    return _repository.incomingRedemption(id);
  }

  Future<ConfirmationResult> confirm(String id) async {
    if (!await _biometrics.confirmOwner()) {
      throw const BiometricsNotRecognized();
    }

    return _repository.confirmRedemption(id);
  }

  Future<void> refuse(String id) => _repository.refuseRedemption(id);
}
