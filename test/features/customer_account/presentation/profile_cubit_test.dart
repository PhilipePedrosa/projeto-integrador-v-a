import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/customer_account/domain/delete_account.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/customer_account_fakes.dart';

class FailingAuthRepository extends FakeAuthRepository {
  @override
  Future<void> signOut() async => throw Exception('offline');
}

void main() {
  late FakeCustomerRepository customers;

  ProfileCubit profileWith(FakeAuthRepository repository) {
    customers = FakeCustomerRepository();

    return ProfileCubit(
      signOut: SignOut(
        repository,
        FakeCredentialVault(events: repository.events),
        FakeLocalCache(repository.events),
      ),
      deleteAccount: DeleteAccount(
        customers,
        FakeCredentialVault(events: repository.events),
        FakeLocalCache(repository.events),
      ),
    );
  }

  test('signs out and clears the local cache (criterion 2)', () async {
    final repository = FakeAuthRepository();
    final profile = profileWith(repository);

    await profile.signOut();

    expect(repository.events, ['sign out', 'delete credential', 'clear cache']);
    expect(profile.state.signedOut, isTrue);
    expect(profile.state.isBusy, isFalse);
  });

  test('tells that the sign-out could not be done', () async {
    final profile = profileWith(FailingAuthRepository());

    await profile.signOut();

    expect(profile.state.signedOut, isFalse);
    expect(profile.state.errorMessage, 'Não foi possível sair. Tente de novo.');
  });

  test(
    'deletes the account and leaves the session (HU12 criterion 2)',
    () async {
      final repository = FakeAuthRepository();
      final profile = profileWith(repository);
      final busy = <bool>[];
      final subscription = profile.stream.listen(
        (state) => busy.add(state.isBusy),
      );

      await profile.deleteAccount();
      await pumpEventQueue();
      await subscription.cancel();

      expect(customers.deleted, 1);
      expect(busy, [true, false]);
      expect(profile.state.signedOut, isTrue);
    },
  );

  test('tells that the account could not be deleted', () async {
    final profile = profileWith(FakeAuthRepository());
    customers.deletionFailure = Exception('offline');

    await profile.deleteAccount();

    expect(profile.state.signedOut, isFalse);
    expect(profile.state.errorMessage, ProfileCubit.deletionFailed);
  });
}
