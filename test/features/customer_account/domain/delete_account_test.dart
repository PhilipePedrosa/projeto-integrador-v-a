import 'package:conecta/features/customer_account/domain/delete_account.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/customer_account_fakes.dart';

void main() {
  late FakeCustomerRepository repository;
  late List<String> events;
  late DeleteAccount deleteAccount;

  setUp(() {
    repository = FakeCustomerRepository();
    events = [];
    deleteAccount = DeleteAccount(
      repository,
      FakeCredentialVault(events: events),
      FakeLocalCache(events),
    );
  });

  test('deletes the account and then forgets it on the device (HU12 '
      'criterion 2)', () async {
    await deleteAccount.execute();

    expect(repository.deleted, 1);
    expect(events, ['delete login', 'delete credential', 'clear cache']);
  });

  test('keeps the device untouched when the server fails', () async {
    repository.deletionFailure = Exception('offline');

    await expectLater(deleteAccount.execute(), throwsException);

    expect(events, isEmpty);
  });
}
