import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  test('ends the session, the device validation and then the local cache '
      '(sd42)', () async {
    final repository = FakeAuthRepository();

    await SignOut(
      repository,
      FakeCredentialVault(events: repository.events),
      FakeLocalCache(repository.events),
    ).execute();

    expect(repository.events, ['sign out', 'delete credential', 'clear cache']);
  });
}
