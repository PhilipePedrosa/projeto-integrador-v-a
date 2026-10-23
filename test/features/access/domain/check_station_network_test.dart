import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  const proof = NetworkProof(nonce: 'nonce', signature: 'signature');

  Future<bool> available({NetworkProof? withProof, String? credential}) {
    return CheckStationNetwork(
      FakeStationNetworkVerifier(withProof),
      FakeCredentialVault(stored: credential),
    ).execute();
  }

  test('offers the operator access on the station network (RF04)', () async {
    expect(await available(withProof: proof), isTrue);
  });

  test('offers the operator access on a validated administrator device '
      '(RN19B)', () async {
    expect(await available(credential: 'credential'), isTrue);
  });

  test('offers only the customer access elsewhere', () async {
    expect(await available(), isFalse);
  });
}
