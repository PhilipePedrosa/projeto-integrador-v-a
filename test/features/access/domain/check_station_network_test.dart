import 'package:conecta/features/access/domain/check_station_network.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  test('gives the proof of the station network', () async {
    const proof = NetworkProof(nonce: 'nonce', signature: 'signature');

    expect(
      await CheckStationNetwork(FakeStationNetworkVerifier(proof)).execute(),
      same(proof),
    );
  });

  test('gives no proof outside the station network', () async {
    expect(
      await CheckStationNetwork(FakeStationNetworkVerifier(null)).execute(),
      isNull,
    );
  });
}
