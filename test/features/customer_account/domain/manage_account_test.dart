import 'package:conecta/core/domain/address.dart';
import 'package:conecta/features/customer_account/domain/manage_account.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';
import '../../../support/customer_registrations.dart';

void main() {
  late FakeProfileRepository repository;
  late ManageAccount manageAccount;

  setUp(() {
    repository = FakeProfileRepository();
    manageAccount = ManageAccount(repository);
  });

  test('shows the account kept on the device', () async {
    expect(await manageAccount.watch().first, sampleAccount);
  });

  test(
    'saves the changes without the outer spaces (HU10 criterion 1)',
    () async {
      final outcome = await manageAccount.update(
        const ProfileChanges(
          name: ' Maria ',
          lastName: 'Souza ',
          phone: '62988887777',
          email: ' maria@example.com',
          address: Address(
            postalCode: '74000000',
            street: ' Avenida Goiás ',
            district: 'Setor Central ',
            city: 'Goiânia',
            state: 'GO',
          ),
        ),
      );

      expect(outcome, SaveOutcome.sent);
      expect(repository.sent.single.name, 'Maria');
      expect(repository.sent.single.lastName, 'Souza');
      expect(repository.sent.single.email, 'maria@example.com');
      expect(repository.sent.single.address.street, 'Avenida Goiás');
      expect(repository.sent.single.address.district, 'Setor Central');
    },
  );

  test('keeps the change for later without the connection (HU10 criterion '
      '3)', () async {
    repository.offline = true;

    final outcome = await manageAccount.update(
      const ProfileChanges(
        phone: '62988887777',
        email: 'frota@example.com',
        address: sampleAddress,
      ),
    );

    expect(outcome, SaveOutcome.queued);
    expect(await manageAccount.pendingChanges(), 1);
  });
}
