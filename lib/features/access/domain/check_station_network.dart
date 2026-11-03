import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';

class CheckStationNetwork {
  const CheckStationNetwork(this._verifier, this._vault);

  final StationNetworkVerifier _verifier;
  final CredentialVault _vault;

  Future<bool> execute() async {
    return await _verifier.getProof() != null ||
        await _vault.readDeviceCredential() != null;
  }
}
