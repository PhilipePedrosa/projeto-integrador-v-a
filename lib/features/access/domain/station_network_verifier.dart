import 'package:conecta/features/access/domain/network_proof.dart';

abstract interface class StationNetworkVerifier {
  Future<NetworkProof?> getProof();
}
