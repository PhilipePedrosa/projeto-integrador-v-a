import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';

class CheckStationNetwork {
  const CheckStationNetwork(this._verifier);

  final StationNetworkVerifier _verifier;

  Future<NetworkProof?> execute() => _verifier.getProof();
}
