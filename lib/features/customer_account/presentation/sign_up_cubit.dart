import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/features/customer_account/domain/account_holder.dart';
import 'package:conecta/features/customer_account/domain/cnpj_lookup.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:conecta/features/customer_account/domain/register_customer.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_document.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_fields.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_state.dart';
import 'package:conecta/features/customer_account/presentation/terms.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit({
    required this._registerCustomer,
    required this._postalCodeLookup,
    required this._cnpjLookup,
  }) : super(const SignUpState());

  final RegisterCustomer _registerCustomer;
  final PostalCodeLookup _postalCodeLookup;
  final CnpjLookup _cnpjLookup;

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static const _cnpjNotFound = 'CNPJ não encontrado.';
  static const _cnpjUnavailable =
      'Não foi possível consultar o CNPJ. Tente de novo.';

  SignUpFields get _fields => state.fields;

  void choosePersonType(PersonType personType) {
    _changeDocument(_fields.document.copyWith(personType: personType));
  }

  Future<void> enterDocument(String document) async {
    if (_fields.personType == PersonType.individual) {
      _changeDocument(_fields.document.copyWith(cpf: document));

      return;
    }

    _changeDocument(
      _fields.document.copyWith(cnpj: document, company: () => null),
    );

    if (Cnpj(document).isValid()) {
      await retryCompanyLookup();
    }
  }

  Future<void> retryCompanyLookup() async {
    emit(state.copyWith(isBusy: true, companyLookupFailed: false));

    try {
      final company = await _cnpjLookup.lookUp(Cnpj(_fields.cnpj));

      emit(
        state.copyWith(
          fields: _fields.copyWith(
            document: _fields.document.copyWith(company: () => company),
          ),
          isBusy: false,
        ),
      );
    } on CnpjNotFound {
      emit(state.copyWith(isBusy: false, errorMessage: _cnpjNotFound));
    } on CnpjServiceUnavailable {
      emit(
        state.copyWith(
          isBusy: false,
          companyLookupFailed: true,
          errorMessage: _cnpjUnavailable,
        ),
      );
    }
  }

  void enterName(String name) => _change(_fields.copyWith(name: name));

  void enterLastName(String lastName) {
    _change(_fields.copyWith(lastName: lastName));
  }

  void enterPhone(String phone) {
    _change(_fields.copyWith(phone: _digits(phone)));
  }

  void enterEmail(String email) {
    _change(_fields.copyWith(email: email.trim()));
  }

  Future<void> enterPostalCode(String postalCode) async {
    final digits = _digits(postalCode);

    _change(_fields.copyWith(postalCode: digits, address: () => null));

    if (digits.length != 8) {
      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final address = await _postalCodeLookup.lookUp(digits);

      emit(
        state.copyWith(
          fields: _fields.copyWith(address: () => address),
          isBusy: false,
        ),
      );
    } on PostalCodeNotFound {
      emit(state.copyWith(isBusy: false, errorMessage: 'CEP não encontrado.'));
    } on PostalCodeServiceUnavailable {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: 'Não foi possível consultar o CEP. Tente de novo.',
        ),
      );
    }
  }

  void enterStreet(String street) => _changeAddress(street: street);

  void enterDistrict(String district) => _changeAddress(district: district);

  void enterPassword(String password) {
    _change(_fields.copyWith(password: password));
  }

  void enterConfirmation(String confirmation) {
    _change(_fields.copyWith(confirmation: confirmation));
  }

  void setTermsAccepted(bool accepted) {
    emit(state.copyWith(termsAccepted: accepted));
  }

  void setMarketingConsent(bool granted) {
    emit(state.copyWith(marketingConsent: granted));
  }

  void continueToNextStep() {
    if (state.isLastStep) {
      return;
    }

    final error = _stepError();

    if (error != null) {
      emit(state.copyWith(errorMessage: error));

      return;
    }

    emit(state.copyWith(step: state.steps[state.stepNumber]));
  }

  void goBack() {
    if (state.stepNumber > 1) {
      emit(state.copyWith(step: state.steps[state.stepNumber - 2]));
    }
  }

  Future<void> createAccount() async {
    final error = _accountError();

    if (error != null) {
      emit(state.copyWith(errorMessage: error));

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final session = await _registerCustomer.execute(_registration());

      emit(state.copyWith(isBusy: false, session: session));
    } on Exception catch (exception) {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: _registrationError(exception),
        ),
      );
    }
  }

  String? _stepError() {
    return switch (state.step) {
      SignUpStep.document => _documentError(),
      SignUpStep.personalData
          when _fields.name.trim().isEmpty || _fields.lastName.trim().isEmpty =>
        'Informe o nome e o sobrenome.',
      SignUpStep.contact when _fields.phone.length < 10 =>
        'Informe o telefone com DDD.',
      SignUpStep.contact when !_email.hasMatch(_fields.email) =>
        'Informe um e-mail válido.',
      SignUpStep.address => _addressError(_fields.address),
      _ => null,
    };
  }

  String? _documentError() {
    if (_fields.personType == PersonType.individual) {
      return Cpf(_fields.cpf).isValid() ? null : 'Informe um CPF válido.';
    }

    if (!Cnpj(_fields.cnpj).isValid()) {
      return 'Informe um CNPJ válido.';
    }

    if (_fields.company != null) {
      return null;
    }

    return state.companyLookupFailed ? _cnpjUnavailable : _cnpjNotFound;
  }

  String? _addressError(Address? address) {
    if (address == null) {
      return 'Informe um CEP válido.';
    }

    return address.street.trim().isEmpty || address.district.trim().isEmpty
        ? 'Informe o logradouro e o bairro.'
        : null;
  }

  String? _accountError() {
    if (!state.termsAccepted) {
      return 'Aceite os termos para criar a conta.';
    }

    try {
      Password.create(_fields.password);
    } on FormatException {
      return 'A senha deve ter 6 números.';
    }

    return _fields.password == _fields.confirmation
        ? null
        : 'As senhas não conferem.';
  }

  CustomerRegistration _registration() {
    return CustomerRegistration(
      holder: _holder(),
      phone: _fields.phone,
      email: _fields.email,
      address: _fields.address!,
      password: Password.create(_fields.password),
      acceptedTermsVersion: termsVersion,
      marketingConsent: state.marketingConsent,
    );
  }

  AccountHolder _holder() {
    return switch (_fields.personType) {
      PersonType.individual => IndividualHolder(
        cpf: Cpf(_fields.cpf),
        name: _fields.name.trim(),
        lastName: _fields.lastName.trim(),
      ),
      PersonType.company => CompanyHolder(
        cnpj: Cnpj(_fields.cnpj),
        data: _fields.company!,
      ),
    };
  }

  String _registrationError(Exception exception) {
    final document = _fields.personType == PersonType.company ? 'CNPJ' : 'CPF';

    return switch (exception) {
      AccountAlreadyExists() => 'Já existe uma conta para este $document.',
      EmailAlreadyInUse() => 'Este e-mail já está em uso em outra conta.',
      _ => 'Não foi possível criar a conta. Tente de novo.',
    };
  }

  void _change(SignUpFields fields) => emit(state.copyWith(fields: fields));

  void _changeDocument(SignUpDocument document) {
    _change(_fields.copyWith(document: document));
  }

  void _changeAddress({String? street, String? district}) {
    final current = _fields.address;

    if (current == null) {
      return;
    }

    final address = Address(
      postalCode: current.postalCode,
      street: street ?? current.street,
      district: district ?? current.district,
      city: current.city,
      state: current.state,
    );

    _change(_fields.copyWith(address: () => address));
  }

  static String _digits(String input) => input.replaceAll(RegExp(r'\D'), '');
}
