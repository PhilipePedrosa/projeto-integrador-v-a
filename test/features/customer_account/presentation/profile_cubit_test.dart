import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

class FailingAuthRepository extends FakeAuthRepository {
  @override
  Future<void> signOut() async => throw Exception('offline');
}

void main() {
  test('signs out and clears the local cache (criterion 2)', () async {
    final repository = FakeAuthRepository();
    final profile = ProfileCubit(
      signOut: SignOut(
        repository,
        FakeCredentialVault(events: repository.events),
        FakeLocalCache(repository.events),
      ),
    );

    await profile.signOut();

    expect(repository.events, ['sign out', 'delete credential', 'clear cache']);
    expect(profile.state.signedOut, isTrue);
    expect(profile.state.isBusy, isFalse);
  });

  test('tells that the sign-out could not be done', () async {
    final repository = FailingAuthRepository();
    final profile = ProfileCubit(
      signOut: SignOut(
        repository,
        FakeCredentialVault(events: repository.events),
        FakeLocalCache(repository.events),
      ),
    );

    await profile.signOut();

    expect(profile.state.signedOut, isFalse);
    expect(profile.state.errorMessage, 'Não foi possível sair. Tente de novo.');
  });
}
