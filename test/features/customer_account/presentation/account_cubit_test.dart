import 'package:conecta/features/customer_account/domain/manage_account.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/presentation/account_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';
import '../../../support/customer_registrations.dart';

void main() {
  late FakeProfileRepository repository;

  const retry = Duration(milliseconds: 20);

  AccountCubit cubit() {
    return AccountCubit(
      manageAccount: ManageAccount(repository),
      retryInterval: retry,
    );
  }

  setUp(() => repository = FakeProfileRepository());

  test('shows the account and synchronizes it when it starts', () async {
    final account = cubit();

    await account.start();

    expect(account.state.account, sampleAccount);
    expect(repository.synchronizations, 1);
    expect(account.state.pendingChanges, 0);
  });

  test('shows the account kept on the device without the connection', () async {
    repository.offline = true;
    final account = cubit();

    await account.start();

    expect(account.state.account, sampleAccount);
    expect(account.state.lastSynchronizedAt, DateTime(2026, 11, 30, 19, 5));
  });

  test(
    'tries again until the queued change is sent (HU10 criterion 3)',
    () async {
      repository.offline = true;
      final account = cubit();
      await account.start();
      await repository.save(
        const ProfileChanges(
          phone: '62988887777',
          email: 'maria@example.com',
          address: sampleAddress,
        ),
      );
      await account.refresh();

      expect(account.state.pendingChanges, 1);

      repository.offline = false;
      await Future<void>.delayed(retry * 3);

      expect(repository.sent, hasLength(1));
      expect(account.state.pendingChanges, 0);

      final attempts = repository.synchronizations;
      await Future<void>.delayed(retry * 3);

      expect(repository.synchronizations, attempts);
      await account.close();
    },
  );

  test('keeps the default interval of the new attempts', () {
    expect(AccountCubit.defaultRetryInterval, const Duration(seconds: 30));
  });
}
