import 'package:conecta/core/domain/address.dart';

class AddressModel {
  const AddressModel(this._json, this._postalCode);

  factory AddressModel.fromViaCepJson(
    Map<String, Object?> json,
    String postalCode,
  ) {
    return AddressModel(json, postalCode);
  }

  final Map<String, Object?> _json;
  final String _postalCode;

  Address toEntity() {
    return Address(
      postalCode: _postalCode,
      street: _json['logradouro'] as String? ?? '',
      district: _json['bairro'] as String? ?? '',
      city: _json['localidade'] as String? ?? '',
      state: _json['uf'] as String? ?? '',
    );
  }
}
