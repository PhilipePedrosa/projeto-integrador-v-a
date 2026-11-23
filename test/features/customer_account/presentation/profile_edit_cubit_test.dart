import 'dart:async';

import 'package:conecta/core/domain/address.dart';
import 'package:conecta/features/customer_account/domain/manage_account.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:conecta/features/customer_account/presentation/profile_edit_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';

void main() {
  late FakeProfileRepository repository;
  late FakePostalCodeLookup postalCodes;

  ProfileEditCubit cubit({bool company = false, Exception? lookupFailure}) {
    repository = FakeProfileRepository();
    postalCodes = FakePostalCodeLookup(failure: lookupFailure);

    return ProfileEditCubit(
      manageAccount: ManageAccount(repository),
      postalCodeLookup: postalCodes,
      account: company ? sampleCompanyAccount : sampleAccount,
    );
  }

  test('starts with the data of the account', () {
    final edition = cubit();

    expect(edition.state.fields.name, 'Maria');
    expect(edition.state.fields.lastName, 'Souza');
    expect(edition.state.fields.phone, '62999998888');
    expect(edition.state.fields.postalCode, '74000000');
    expect(edition.state.fields.address!.street, 'Avenida Goiás');
  });

  test('saves the new phone (HU10 criterion 1)', () async {
    final edition = cubit()..enterPhone('(62) 98888-7777');
    final busy = <bool>[];
    final subscription = edition.stream.listen(
      (state) => busy.add(state.isBusy),
    );

    await edition.save();
    await pumpEventQueue();
    await subscription.cancel();

    expect(repository.sent.single.phone, '62988887777');
    expect(repository.sent.single.name, 'Maria');
    expect(busy, [true, false]);
    expect(edition.state.outcome, SaveOutcome.sent);
  });

  test('does not send the names of a company', () async {
    final edition = cubit(company: true);

    await edition.save();

    expect(repository.sent.single.name, isNull);
    expect(repository.sent.single.lastName, isNull);
  });

  test(
    'tells that the change waits for the connection (HU10 criterion 3)',
    () async {
      final edition = cubit();
      repository.offline = true;

      await edition.save();

      expect(edition.state.outcome, SaveOutcome.queued);
    },
  );

  test('fills the address again when the postal code changes (sd11)', () async {
    final edition = cubit();
    unawaited(edition.enterPostalCode('00000-000'));

    expect(edition.state.fields.address, isNull);

    await edition.enterPostalCode('74000-000');

    expect(edition.state.fields.address!.city, 'Goiânia');
  });

  for (final (description, change, message) in [
    (
      'the name',
      (ProfileEditCubit c) => c.enterName(' '),
      'Informe o nome e o sobrenome.',
    ),
    (
      'the phone',
      (ProfileEditCubit c) => c.enterPhone('6299'),
      'Informe o telefone com DDD.',
    ),
    (
      'the e-mail',
      (ProfileEditCubit c) => c.enterEmail('maria'),
      'Informe um e-mail válido.',
    ),
    (
      'the street',
      (ProfileEditCubit c) => c.enterStreet(' '),
      'Informe o logradouro e o bairro.',
    ),
  ]) {
    test('does not save without $description', () async {
      final edition = cubit();
      change(edition);

      await edition.save();

      expect(repository.sent, isEmpty);
      expect(edition.state.errorMessage, message);
    });
  }

  test('tells that the e-mail belongs to another account', () async {
    final edition = cubit();
    repository.saveFailure = const EmailAlreadyInUse();

    await edition.save();

    expect(edition.state.outcome, isNull);
    expect(edition.state.errorMessage, 'Esse e-mail já está em outra conta.');
  });

  test('tells that the change could not be saved', () async {
    final edition = cubit();
    repository.saveFailure = Exception('boom');

    await edition.save();

    expect(edition.state.errorMessage, ProfileEditCubit.saveFailed);
  });

  test('keeps the edited district in the address', () {
    final edition = cubit()..enterDistrict('Setor Oeste');

    expect(
      edition.state.fields.address,
      isA<Address>().having((a) => a.district, 'district', 'Setor Oeste'),
    );
  });

  test('saves the changed last name', () async {
    final edition = cubit()..enterLastName('Lima');

    await edition.save();

    expect(repository.sent.single.lastName, 'Lima');
  });

  test('stays busy while the postal code is looked up', () async {
    final edition = cubit();
    final busy = <bool>[];
    final subscription = edition.stream.listen(
      (state) => busy.add(state.isBusy),
    );

    await edition.enterPostalCode('74000-000');
    await pumpEventQueue();
    await subscription.cancel();

    expect(busy, [false, true, false]);
  });

  test('tells that the postal code was not found', () async {
    final edition = cubit();

    await edition.enterPostalCode('00000-000');

    expect(edition.state.errorMessage, 'CEP não encontrado.');
    expect(edition.state.isBusy, isFalse);
  });

  test('tells that the postal code could not be looked up', () async {
    final edition = cubit(lookupFailure: const PostalCodeServiceUnavailable());

    await edition.enterPostalCode('74000-000');

    expect(
      edition.state.errorMessage,
      'Não foi possível consultar o CEP. Tente de novo.',
    );
    expect(edition.state.isBusy, isFalse);
  });
}
