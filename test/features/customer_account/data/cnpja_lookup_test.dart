import 'dart:async';
import 'dart:convert';

import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/features/customer_account/data/cnpja_lookup.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  http.Response office({String? alias = 'Cerrado Log'}) {
    return http.Response(
      jsonEncode({
        'taxId': '12ABC34501DE35',
        'alias': alias,
        'company': {'name': 'Transportes Cerrado Ltda.'},
        'status': {'id': 2, 'text': 'Ativa'},
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  test('fills the legal name, the trade name and the status (RF11)', () async {
    Uri? requested;
    final lookup = CnpjaLookup(
      MockClient((request) async {
        requested = request.url;

        return office();
      }),
    );

    final company = await lookup.lookUp(Cnpj('12.ABC.345/01DE-35'));

    expect(
      requested,
      Uri.parse('https://open.cnpja.com/office/12ABC34501DE35'),
    );
    expect(company.legalName, 'Transportes Cerrado Ltda.');
    expect(company.tradeName, 'Cerrado Log');
    expect(company.registrationStatus, 'Ativa');
  });

  test('keeps the trade name empty when the company has none', () async {
    final lookup = CnpjaLookup(MockClient((_) async => office(alias: null)));

    final company = await lookup.lookUp(Cnpj('12ABC34501DE35'));

    expect(company.tradeName, isNull);
  });

  test('waits for an answer that takes a moment to arrive', () async {
    final lookup = CnpjaLookup(
      MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));

        return office();
      }),
    );

    final company = await lookup.lookUp(Cnpj('12ABC34501DE35'));

    expect(company.legalName, 'Transportes Cerrado Ltda.');
  });

  test('reports a CNPJ that the CNPJá does not know', () async {
    for (final status in [400, 404]) {
      final lookup = CnpjaLookup(
        MockClient((_) async => http.Response('{}', status)),
      );

      await expectLater(
        lookup.lookUp(Cnpj('11222333000181')),
        throwsA(isA<CnpjNotFound>()),
      );
    }
  });

  test('reports an invalid CNPJ without calling the CNPJá', () async {
    var calls = 0;
    final lookup = CnpjaLookup(
      MockClient((_) async {
        calls++;

        return office();
      }),
    );

    await expectLater(
      lookup.lookUp(Cnpj('11222333000182')),
      throwsA(isA<CnpjNotFound>()),
    );
    expect(calls, 0);
  });

  test('reports when the CNPJá is unavailable', () async {
    final limited = CnpjaLookup(
      MockClient((_) async => http.Response('', 429)),
    );
    final failing = CnpjaLookup(
      MockClient((_) async => http.Response('', 503)),
    );
    final unreachable = CnpjaLookup(
      MockClient((_) async => throw http.ClientException('offline')),
    );
    final slow = CnpjaLookup(
      MockClient((_) => Completer<http.Response>().future),
      timeout: Duration.zero,
    );

    for (final lookup in [limited, failing, unreachable, slow]) {
      await expectLater(
        lookup.lookUp(Cnpj('12ABC34501DE35')),
        throwsA(isA<CnpjServiceUnavailable>()),
      );
    }
  });
}
