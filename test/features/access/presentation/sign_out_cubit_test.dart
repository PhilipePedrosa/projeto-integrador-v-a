import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/access/presentation/sign_out_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

class FailingAuthRepository extends FakeAuthRepository {
  @override
  Future<void> signOut() async => throw Exception('offline');
}

void main() {
  SignOutCubit cubit(FakeAuthRepository repository) {
    return SignOutCubit(
      signOut: SignOut(
        repository,
        FakeCredentialVault(events: repository.events),
        FakeLocalCache(repository.events),
      ),
    );
  }

  test('signs the operator out (RF08)', () async {
    final repository = FakeAuthRepository();
    final signOut = cubit(repository);

    await signOut.signOut();

    expect(signOut.state.signedOut, isTrue);
    expect(repository.events, ['sign out', 'delete credential', 'clear cache']);
  });

  test('tells that the sign-out could not be done', () async {
    final signOut = cubit(FailingAuthRepository());

    await signOut.signOut();

    expect(signOut.state.signedOut, isFalse);
    expect(signOut.state.errorMessage, 'Não foi possível sair. Tente de novo.');
  });
}
