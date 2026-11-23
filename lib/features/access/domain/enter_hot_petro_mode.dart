import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';

class EnterHotPetroMode {
  const EnterHotPetroMode(this._repository, this._verifier);

  final AuthRepository _repository;
  final StationNetworkVerifier _verifier;

  Future<Session> execute() async {
    final proof = await _verifier.getProof();

    if (proof == null) {
      throw const OutsideStationNetwork();
    }

    return _repository.enterHotPetroMode(proof);
  }
}
