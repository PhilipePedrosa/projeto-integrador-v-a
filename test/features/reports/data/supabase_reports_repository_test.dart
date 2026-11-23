import 'dart:convert';

import 'package:conecta/features/reports/data/supabase_reports_repository.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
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
}
