import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/features/customer_account/domain/account_holder.dart';
import 'package:conecta/features/customer_account/domain/register_customer.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_cubit.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_state.dart';
import 'package:conecta/features/customer_account/presentation/terms.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/customer_account_fakes.dart';
import '../../../support/customer_registrations.dart';

void main() {
  late FakeCustomerRepository repository;
  late FakeCnpjLookup cnpjLookup;

  SignUpCubit cubit({
    Exception? registrationFailure,
    Exception? lookupFailure,
    Exception? cnpjFailure,
  }) {
    repository = FakeCustomerRepository(failure: registrationFailure);
    cnpjLookup = FakeCnpjLookup(failure: cnpjFailure);

    return SignUpCubit(
      registerCustomer: RegisterCustomer(repository),
      postalCodeLookup: FakePostalCodeLookup(failure: lookupFailure),
      cnpjLookup: cnpjLookup,
    );
  }

  SignUpCubit untilContact({Exception? registrationFailure}) {
    return cubit(registrationFailure: registrationFailure)
      ..enterDocument('529.982.247-25')
      ..continueToNextStep()
      ..enterName('Maria')
      ..enterLastName('Souza')
      ..continueToNextStep();
  }

  Future<SignUpCubit> untilPassword({Exception? registrationFailure}) async {
    final signUp = untilContact(registrationFailure: registrationFailure)
      ..enterPhone('(62) 99999-8888')
      ..enterEmail('maria@example.com')
      ..continueToNextStep();

    await signUp.enterPostalCode('74000-000');
    signUp
      ..continueToNextStep()
      ..enterPassword('482915')
      ..enterConfirmation('482915');

    return signUp;
  }

  group('steps', () {
    test('starts on the document step with the progress of one step', () {
      final state = cubit().state;

      expect(state.step, SignUpStep.document);
      expect(state.progress, 1 / SignUpStep.values.length);
    });

    test('goes through the steps of an individual customer', () async {
      final signUp = await untilPassword();

      expect(signUp.state.step, SignUpStep.password);
      expect(signUp.state.progress, 1);
      expect(signUp.state.errorMessage, isNull);
    });

    test('goes back to the previous step', () {
      final signUp = untilContact()..goBack();

      expect(signUp.state.step, SignUpStep.personalData);
    });

    test('does not continue with an invalid CPF', () {
      final signUp = cubit()
        ..enterDocument('529.982.247-24')
        ..continueToNextStep();

      expect(signUp.state.step, SignUpStep.document);
      expect(signUp.state.errorMessage, 'Informe um CPF válido.');
    });

    test('does not continue without the last name', () {
      final signUp = cubit()
        ..enterDocument('52998224725')
        ..continueToNextStep()
        ..enterName('Maria')
        ..enterLastName(' ')
        ..continueToNextStep();

      expect(signUp.state.step, SignUpStep.personalData);
      expect(signUp.state.errorMessage, 'Informe o nome e o sobrenome.');
    });

    test('does not continue with a phone without the area code', () {
      final signUp = untilContact()
        ..enterPhone('99999-8888')
        ..enterEmail('maria@example.com')
        ..continueToNextStep();

      expect(signUp.state.step, SignUpStep.contact);
      expect(signUp.state.errorMessage, 'Informe o telefone com DDD.');
    });

    test('does not continue with an invalid email', () {
      final signUp = untilContact()
        ..enterPhone('62999998888')
        ..enterEmail('maria@example')
        ..continueToNextStep();

      expect(signUp.state.step, SignUpStep.contact);
      expect(signUp.state.errorMessage, 'Informe um e-mail válido.');
    });

    test('clears the error when the customer changes the data', () {
      final signUp = cubit()
        ..enterDocument('1')
        ..continueToNextStep()
        ..enterDocument('52998224725');

      expect(signUp.state.errorMessage, isNull);
    });
  });

  group('address', () {
    SignUpCubit untilAddress({Exception? lookupFailure}) {
      return cubit(lookupFailure: lookupFailure)
        ..enterDocument('52998224725')
        ..continueToNextStep()
        ..enterName('Maria')
        ..enterLastName('Souza')
        ..continueToNextStep()
        ..enterPhone('62999998888')
        ..enterEmail('maria@example.com')
        ..continueToNextStep();
    }

    test('fills the address from the postal code (criterion 2)', () async {
      final signUp = untilAddress();

      await signUp.enterPostalCode('74000-000');

      expect(signUp.state.fields.address, sampleAddress);
      expect(signUp.state.isBusy, isFalse);
    });

    test('shows the progress while looking up the postal code', () async {
      final signUp = untilAddress();

      final lookup = signUp.enterPostalCode('74000-000');

      expect(signUp.state.isBusy, isTrue);

      await lookup;

      expect(signUp.state.isBusy, isFalse);
    });

    test('shows that the postal code was not found', () async {
      final signUp = untilAddress();

      await signUp.enterPostalCode('00000-000');

      expect(signUp.state.fields.address, isNull);
      expect(signUp.state.errorMessage, 'CEP não encontrado.');
    });

    test('shows that the postal code service is unavailable', () async {
      final signUp = untilAddress(
        lookupFailure: const PostalCodeServiceUnavailable(),
      );

      await signUp.enterPostalCode('74000-000');

      expect(
        signUp.state.errorMessage,
        'Não foi possível consultar o CEP. Tente de novo.',
      );
    });

    test('does not look up an incomplete postal code', () async {
      final signUp = untilAddress();

      await signUp.enterPostalCode('74000-000');
      await signUp.enterPostalCode('74000-00');
      signUp.continueToNextStep();

      expect(signUp.state.fields.address, isNull);
      expect(signUp.state.step, SignUpStep.address);
      expect(signUp.state.errorMessage, 'Informe um CEP válido.');
    });

    test('lets the customer change the street and the district', () async {
      final signUp = untilAddress();

      await signUp.enterPostalCode('74000-000');
      signUp
        ..enterStreet('Rua 10')
        ..enterDistrict('Setor Oeste');

      expect(signUp.state.fields.address?.street, 'Rua 10');
      expect(signUp.state.fields.address?.district, 'Setor Oeste');
      expect(signUp.state.fields.address?.city, sampleAddress.city);
    });

    test('does not continue without the street', () async {
      final signUp = untilAddress();

      await signUp.enterPostalCode('74000-000');
      signUp
        ..enterStreet('')
        ..continueToNextStep();

      expect(signUp.state.step, SignUpStep.address);
      expect(signUp.state.errorMessage, 'Informe o logradouro e o bairro.');
    });
  });

  group('account', () {
    test('creates the account with the accepted terms (criterion 1)', () async {
      final signUp = await untilPassword()
        ..setTermsAccepted(true)
        ..setMarketingConsent(true);

      await signUp.createAccount();

      final registration = repository.registrations.single;

      expect(signUp.state.session?.userId, 'new-user');
      final holder = registration.holder as IndividualHolder;

      expect(holder.cpf.value, '52998224725');
      expect(holder.name, 'Maria');
      expect(holder.lastName, 'Souza');
      expect(registration.phone, '62999998888');
      expect(registration.address, sampleAddress);
      expect(registration.acceptedTermsVersion, termsVersion);
      expect(registration.marketingConsent, isTrue);
    });

    test('shows the progress while creating the account', () async {
      final signUp = await untilPassword()
        ..setTermsAccepted(true);

      final creation = signUp.createAccount();

      expect(signUp.state.isBusy, isTrue);

      await creation;

      expect(signUp.state.isBusy, isFalse);
    });

    test('leaves the promotions unauthorized by default', () async {
      final signUp = await untilPassword()
        ..setTermsAccepted(true);

      await signUp.createAccount();

      expect(repository.registrations.single.marketingConsent, isFalse);
    });

    test(
      'does not create the account without the terms (criterion 3)',
      () async {
        final signUp = await untilPassword();

        await signUp.createAccount();

        expect(repository.registrations, isEmpty);
        expect(signUp.state.session, isNull);
        expect(
          signUp.state.errorMessage,
          'Aceite os termos para criar a conta.',
        );
      },
    );

    test('does not create the account with a password of other size', () async {
      final signUp = await untilPassword()
        ..setTermsAccepted(true)
        ..enterPassword('4829')
        ..enterConfirmation('4829');

      await signUp.createAccount();

      expect(repository.registrations, isEmpty);
      expect(signUp.state.errorMessage, 'A senha deve ter 6 números.');
    });

    test('does not create the account when the passwords differ', () async {
      final signUp = await untilPassword()
        ..setTermsAccepted(true)
        ..enterConfirmation('482916');

      await signUp.createAccount();

      expect(repository.registrations, isEmpty);
      expect(signUp.state.errorMessage, 'As senhas não conferem.');
    });

    test('tells that the CPF already has an account (criterion 4)', () async {
      final signUp =
          await untilPassword(registrationFailure: const AccountAlreadyExists())
            ..setTermsAccepted(true);

      await signUp.createAccount();

      expect(signUp.state.session, isNull);
      expect(signUp.state.isBusy, isFalse);
      expect(signUp.state.errorMessage, 'Já existe uma conta para este CPF.');
    });

    test('tells that the email is in use by another account', () async {
      final signUp =
          await untilPassword(registrationFailure: const EmailAlreadyInUse())
            ..setTermsAccepted(true);

      await signUp.createAccount();

      expect(
        signUp.state.errorMessage,
        'Este e-mail já está em uso em outra conta.',
      );
    });

    test('tells that the account could not be created', () async {
      final signUp =
          await untilPassword(registrationFailure: Exception('offline'))
            ..setTermsAccepted(true);

      await signUp.createAccount();

      expect(signUp.state.isBusy, isFalse);
      expect(
        signUp.state.errorMessage,
        'Não foi possível criar a conta. Tente de novo.',
      );
    });
  });

  group('company (HU09)', () {
    Future<SignUpCubit> untilCompanyDocument({
      String cnpj = '12.ABC.345/01DE-35',
      Exception? cnpjFailure,
      Exception? registrationFailure,
    }) async {
      final signUp = cubit(
        cnpjFailure: cnpjFailure,
        registrationFailure: registrationFailure,
      )..choosePersonType(PersonType.company);

      await signUp.enterDocument(cnpj);

      return signUp;
    }

    Future<SignUpCubit> untilCompanyPassword({
      Exception? registrationFailure,
    }) async {
      final signUp = await untilCompanyDocument(
        registrationFailure: registrationFailure,
      );

      signUp
        ..continueToNextStep()
        ..enterPhone('62999998888')
        ..enterEmail('frota@example.com')
        ..continueToNextStep();
      await signUp.enterPostalCode('74000-000');
      signUp
        ..continueToNextStep()
        ..enterPassword('482915')
        ..enterConfirmation('482915')
        ..setTermsAccepted(true);

      return signUp;
    }

    test('starts as an individual customer', () {
      expect(cubit().state.fields.personType, PersonType.individual);
    });

    test('shows the company found at the CNPJá (criterion 1)', () async {
      final signUp = await untilCompanyDocument();

      expect(signUp.state.fields.company, sampleCompany);
      expect(signUp.state.isBusy, isFalse);
      expect(signUp.state.errorMessage, isNull);
    });

    test('accepts the alphanumeric CNPJ in any case (criterion 2)', () async {
      final signUp = await untilCompanyDocument(cnpj: '12.abc.345/01de-35');

      expect(cnpjLookup.requested, ['12ABC34501DE35']);
      expect(signUp.state.fields.company, sampleCompany);
    });

    test('does not look up an incomplete or invalid CNPJ', () async {
      final signUp = await untilCompanyDocument(cnpj: '12.ABC.345/01DE-3');

      await signUp.enterDocument('12.ABC.345/01DE-36');
      signUp.continueToNextStep();

      expect(cnpjLookup.requested, isEmpty);
      expect(signUp.state.step, SignUpStep.document);
      expect(signUp.state.errorMessage, 'Informe um CNPJ válido.');
    });

    test('forgets the company when the CNPJ changes', () async {
      final signUp = await untilCompanyDocument();

      await signUp.enterDocument('12.ABC.345/01DE-3');

      expect(signUp.state.fields.company, isNull);
    });

    test('shows that the CNPJ was not found', () async {
      final signUp = await untilCompanyDocument(cnpj: '11.222.333/0001-81');

      expect(signUp.state.isBusy, isFalse);
      expect(signUp.state.errorMessage, 'CNPJ não encontrado.');

      signUp.continueToNextStep();

      expect(signUp.state.fields.company, isNull);
      expect(signUp.state.step, SignUpStep.document);
      expect(signUp.state.errorMessage, 'CNPJ não encontrado.');
      expect(signUp.state.companyLookupFailed, isFalse);
    });

    test('warns when the CNPJá does not answer and lets the customer try '
        'again (criterion 3)', () async {
      final signUp = await untilCompanyDocument(
        cnpjFailure: const CnpjServiceUnavailable(),
      );
      const warning = 'Não foi possível consultar o CNPJ. Tente de novo.';

      expect(signUp.state.errorMessage, warning);
      expect(signUp.state.companyLookupFailed, isTrue);

      signUp.continueToNextStep();

      expect(signUp.state.step, SignUpStep.document);
      expect(signUp.state.errorMessage, warning);

      cnpjLookup.failure = null;
      await signUp.retryCompanyLookup();

      expect(signUp.state.fields.company, sampleCompany);
      expect(signUp.state.companyLookupFailed, isFalse);
      expect(signUp.state.errorMessage, isNull);
    });

    test('skips the personal data and counts four steps', () async {
      final signUp = await untilCompanyDocument();

      expect(signUp.state.progress, 1 / 4);

      signUp.continueToNextStep();

      expect(signUp.state.step, SignUpStep.contact);
      expect(signUp.state.progress, 2 / 4);

      signUp.goBack();

      expect(signUp.state.step, SignUpStep.document);
    });

    test('keeps the CPF and the CNPJ apart when the type changes', () async {
      final signUp = await untilCompanyDocument();

      signUp.choosePersonType(PersonType.individual);
      await signUp.enterDocument('529.982.247-25');
      signUp.choosePersonType(PersonType.company);

      expect(signUp.state.fields.cpf, '529.982.247-25');
      expect(signUp.state.fields.cnpj, '12.ABC.345/01DE-35');
      expect(signUp.state.fields.company, sampleCompany);
    });

    test('creates the account of the company (RF10)', () async {
      final signUp = await untilCompanyPassword();

      await signUp.createAccount();

      final holder = repository.registrations.single.holder as CompanyHolder;

      expect(signUp.state.session?.userId, 'new-user');
      expect(holder.cnpj.value, '12ABC34501DE35');
      expect(holder.data, sampleCompany);
    });

    test('tells that the CNPJ already has an account', () async {
      final signUp = await untilCompanyPassword(
        registrationFailure: const AccountAlreadyExists(),
      );

      await signUp.createAccount();

      expect(signUp.state.errorMessage, 'Já existe uma conta para este CNPJ.');
    });
  });
}
