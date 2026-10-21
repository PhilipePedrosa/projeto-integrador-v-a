import 'dart:async';
import 'dart:convert';

import 'package:conecta/features/customer_account/data/via_cep_lookup.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('fills the street, district, city and state from ViaCEP', () async {
    Uri? requested;
    final lookup = ViaCepLookup(
      MockClient((request) async {
        requested = request.url;

        return http.Response(
          jsonEncode({
            'cep': '74000-000',
            'logradouro': 'Avenida Goiás',
            'bairro': 'Setor Central',
            'localidade': 'Goiânia',
            'uf': 'GO',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final address = await lookup.lookUp('74000-000');

    expect(requested, Uri.parse('https://viacep.com.br/ws/74000000/json/'));
    expect(address.postalCode, '74000000');
    expect(address.street, 'Avenida Goiás');
    expect(address.district, 'Setor Central');
    expect(address.city, 'Goiânia');
    expect(address.state, 'GO');
  });

  test('reports a postal code that ViaCEP does not know', () async {
    final lookup = ViaCepLookup(
      MockClient((_) async => http.Response('{"erro": "true"}', 200)),
    );

    await expectLater(
      lookup.lookUp('00000000'),
      throwsA(isA<PostalCodeNotFound>()),
    );
  });

  test(
    'reports a postal code without 8 digits without calling ViaCEP',
    () async {
      var calls = 0;
      final lookup = ViaCepLookup(
        MockClient((_) async {
          calls++;

          return http.Response('{}', 200);
        }),
      );

      await expectLater(
        lookup.lookUp('7400'),
        throwsA(isA<PostalCodeNotFound>()),
      );
      expect(calls, 0);
    },
  );

  test('reports when ViaCEP is unavailable', () async {
    final failing = ViaCepLookup(
      MockClient((_) async => http.Response('', 503)),
    );
    final unreachable = ViaCepLookup(
      MockClient((_) async => throw http.ClientException('offline')),
    );
    final slow = ViaCepLookup(
      MockClient((_) => Completer<http.Response>().future),
      timeout: Duration.zero,
    );

    for (final lookup in [failing, unreachable, slow]) {
      await expectLater(
        lookup.lookUp('74000000'),
        throwsA(isA<PostalCodeServiceUnavailable>()),
      );
    }
  });
}
