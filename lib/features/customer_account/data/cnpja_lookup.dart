import 'dart:async';
import 'dart:convert';

import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/features/customer_account/domain/cnpj_lookup.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:http/http.dart' as http;

class CnpjaLookup implements CnpjLookup {
  CnpjaLookup(this._client, {this._timeout = const Duration(seconds: 10)});

  static const _unknownStatuses = {400, 404};

  final http.Client _client;
  final Duration _timeout;

  @override
  Future<CompanyData> lookUp(Cnpj cnpj) async {
    if (!cnpj.isValid()) {
      throw const CnpjNotFound();
    }

    final json = await _fetch(cnpj.value);
    final company = json['company']! as Map<String, Object?>;
    final status = json['status']! as Map<String, Object?>;

    return CompanyData(
      legalName: company['name']! as String,
      tradeName: json['alias'] as String?,
      registrationStatus: status['text']! as String,
    );
  }

  Future<Map<String, Object?>> _fetch(String cnpj) async {
    final url = Uri.parse('https://open.cnpja.com/office/$cnpj');

    try {
      final response = await _client.get(url).timeout(_timeout);

      if (_unknownStatuses.contains(response.statusCode)) {
        throw const CnpjNotFound();
      }

      if (response.statusCode != 200) {
        throw const CnpjServiceUnavailable();
      }

      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, Object?>;
    } on TimeoutException {
      throw const CnpjServiceUnavailable();
    } on http.ClientException {
      throw const CnpjServiceUnavailable();
    }
  }
}
