import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/enter_hot_petro_mode.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  const proof = NetworkProof(nonce: 'nonce', signature: 'signature');

  test('enters the Hot Petro Mode with the proof of the station network '
      '(HU34, RN19)', () async {
    final repository = FakeAuthRepository();

    final session = await EnterHotPetroMode(
      repository,
      FakeStationNetworkVerifier(proof),
    ).execute();

    expect(repository.proofs, [proof]);
    expect(session.role, Role.station);
  });

  test('does not ask the server outside the station network', () async {
    final repository = FakeAuthRepository();

    await expectLater(
      EnterHotPetroMode(repository, FakeStationNetworkVerifier(null)).execute(),
      throwsA(isA<OutsideStationNetwork>()),
    );
    expect(repository.proofs, isEmpty);
  });
}
