import 'dart:async';
import 'dart:convert';

import 'package:conecta/core/domain/address.dart';
import 'package:conecta/features/customer_account/data/address_model.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:http/http.dart' as http;

class ViaCepLookup implements PostalCodeLookup {
  ViaCepLookup(this._client, {this._timeout = const Duration(seconds: 10)});

  static final _postalCodeFormat = RegExp(r'^\d{8}$');

  final http.Client _client;
  final Duration _timeout;

  @override
  Future<Address> lookUp(String postalCode) async {
    final digits = postalCode.replaceAll(RegExp(r'\D'), '');

    if (!_postalCodeFormat.hasMatch(digits)) {
      throw const PostalCodeNotFound();
    }

    final json = await _fetch(digits);

    if (json.containsKey('erro')) {
      throw const PostalCodeNotFound();
    }

    return AddressModel.fromViaCepJson(json, digits).toEntity();
  }

  Future<Map<String, Object?>> _fetch(String digits) async {
    final url = Uri.parse('https://viacep.com.br/ws/$digits/json/');

    try {
      final response = await _client.get(url).timeout(_timeout);

      if (response.statusCode != 200) {
        throw const PostalCodeServiceUnavailable();
      }

      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, Object?>;
    } on TimeoutException {
      throw const PostalCodeServiceUnavailable();
    } on http.ClientException {
      throw const PostalCodeServiceUnavailable();
    }
  }
}
