import 'dart:convert';

import 'package:conecta/features/reports/data/supabase_reports_repository.dart';
import 'package:conecta/features/reports/domain/activity_entry.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  late MockSupabaseClient client;
  late List<http.Request> requests;

  void respondWith(Object? body) {
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        httpClient: MockClient((request) async {
          requests.add(request);

          return http.Response(
            jsonEncode(body),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  }

  setUp(() {
    client = MockSupabaseClient();
    requests = [];
  });

  test('reads the redemptions of each operator in the period (HU35)', () async {
    respondWith([
      {'name': 'João Pereira', 'username': 'joao.frentista', 'redemptions': 12},
    ]);

    final counts = await SupabaseReportsRepository(client)
        .redemptionsByOperator(
          ReportPeriod(start: DateTime(2026, 11), end: DateTime(2026, 11, 30)),
        );

    expect(requests.single.url.path, '/rest/v1/rpc/redemptions_by_operator');
    expect(jsonDecode(requests.single.body), {
      'p_start': '2026-11-01',
      'p_end': '2026-11-30',
    });
    expect(counts.single.name, 'João Pereira');
    expect(counts.single.username, 'joao.frentista');
    expect(counts.single.redemptions, 12);
  });

  test('reads the movement of the period (HU36 criterion 2)', () async {
    respondWith([
      {
        'occurred_at': '2026-11-03T11:15:00+00:00',
        'kind': 'Abastecimento',
        'customer': 'Maria Souza',
        'operator': null,
        'items': null,
        'fuel': 'Gasolina comum',
        'liters': 38.2,
        'points': 38.2,
      },
      {
        'occurred_at': '2026-11-20T17:32:00+00:00',
        'kind': 'Resgate',
        'customer': 'Maria Souza',
        'operator': 'João Pereira',
        'items': '2× Lavagem simples',
        'fuel': null,
        'liters': null,
        'points': 160,
      },
    ]);

    final entries = await SupabaseReportsRepository(client).activity(
      ReportPeriod(start: DateTime(2026, 11), end: DateTime(2026, 11, 30)),
    );

    expect(requests.single.url.path, '/rest/v1/rpc/activity_report');
    expect(jsonDecode(requests.single.body), {
      'p_start': '2026-11-01',
      'p_end': '2026-11-30',
    });
    expect(entries.first.kind, ActivityKind.refueling);
    expect(entries.first.occurredAt, DateTime.utc(2026, 11, 3, 11, 15));
    expect(entries.first.fuel, 'Gasolina comum');
    expect(entries.first.liters, Decimal.parse('38.2'));
    expect(entries.last.kind, ActivityKind.redemption);
    expect(entries.last.operator, 'João Pereira');
    expect(entries.last.items, '2× Lavagem simples');
    expect(entries.last.liters, isNull);
    expect(entries.last.points, Decimal.fromInt(160));
  });
}
