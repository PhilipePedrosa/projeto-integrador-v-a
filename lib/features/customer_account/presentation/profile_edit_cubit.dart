import 'package:conecta/core/domain/address.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/manage_account.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:conecta/features/customer_account/presentation/profile_edit_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/customer_account/presentation/profile_edit_state.dart';

class ProfileEditCubit extends Cubit<ProfileEditState> {
  ProfileEditCubit({
    required this._manageAccount,
    required this._postalCodeLookup,
    required this.account,
  }) : super(
         ProfileEditState(
           fields: ProfileEditFields(
             name: account.profile.name ?? '',
             lastName: account.profile.lastName ?? '',
             phone: account.profile.phone ?? '',
             email: account.profile.email ?? '',
             postalCode: account.profile.address?.postalCode ?? '',
             address: account.profile.address,
           ),
         ),
       );

  static const saveFailed = 'Não foi possível salvar. Tente de novo.';
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final ManageAccount _manageAccount;
  final PostalCodeLookup _postalCodeLookup;
  final CustomerAccount account;

  ProfileEditFields get _fields => state.fields;

  void enterName(String name) => _change(_fields.copyWith(name: name));

  void enterLastName(String lastName) {
    _change(_fields.copyWith(lastName: lastName));
  }

  void enterPhone(String phone) =>
      _change(_fields.copyWith(phone: _digits(phone)));

  void enterEmail(String email) => _change(_fields.copyWith(email: email));

  void enterStreet(String street) => _changeAddress(street: street);

  void enterDistrict(String district) => _changeAddress(district: district);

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
          isBusy: false,
          fields: _fields.copyWith(address: () => address),
        ),
      );
    } on PostalCodeNotFound {
      emit(state.copyWith(isBusy: false, errorMessage: 'CEP não encontrado.'));
    } on Exception {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: 'Não foi possível consultar o CEP. Tente de novo.',
        ),
      );
    }
  }

  Future<void> save() async {
    final error = _error();

    if (error != null) {
      emit(state.copyWith(errorMessage: error));

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      final outcome = await _manageAccount.update(_changes());

      emit(state.copyWith(isBusy: false, outcome: outcome));
    } on EmailAlreadyInUse {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: 'Esse e-mail já está em outra conta.',
        ),
      );
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: saveFailed));
    }
  }

  ProfileChanges _changes() {
    return ProfileChanges(
      name: account.isCompany ? null : _fields.name,
      lastName: account.isCompany ? null : _fields.lastName,
      phone: _fields.phone,
      email: _fields.email,
      address: _fields.address!,
    );
  }

  String? _error() {
    final address = _fields.address;

    if (!account.isCompany &&
        (_fields.name.trim().isEmpty || _fields.lastName.trim().isEmpty)) {
      return 'Informe o nome e o sobrenome.';
    }

    if (_fields.phone.length < 10) {
      return 'Informe o telefone com DDD.';
    }

    if (!_email.hasMatch(_fields.email.trim())) {
      return 'Informe um e-mail válido.';
    }

    if (address == null) {
      return 'Informe um CEP válido.';
    }

    return address.street.trim().isEmpty || address.district.trim().isEmpty
        ? 'Informe o logradouro e o bairro.'
        : null;
  }

  void _changeAddress({String? street, String? district}) {
    final address = _fields.address;

    if (address == null) {
      return;
    }

    _change(
      _fields.copyWith(
        address: () => Address(
          postalCode: address.postalCode,
          street: street ?? address.street,
          district: district ?? address.district,
          city: address.city,
          state: address.state,
        ),
      ),
    );
  }

  void _change(ProfileEditFields fields) =>
      emit(state.copyWith(fields: fields));

  static String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');
}
