import 'dart:convert';

import 'package:conecta/features/sales_import/data/supabase_sales_import_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  late MockSupabaseClient client;
  late List<http.Request> requests;

  void answer(Object body) {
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

  test('asks the server whether the week before the reference was imported '
      '(sd37)', () async {
    answer(false);

    final imported = await SupabaseSalesImportRepository(client)
        .weekImported(DateTime.utc(2026, 11, 23, 12));

    expect(requests.single.url.path, '/rest/v1/rpc/previous_week_imported');
    expect(jsonDecode(requests.single.body), {
      'p_reference': '2026-11-23T12:00:00.000Z',
    });
    expect(imported, isFalse);
  });

  test('sends the reference in UTC', () async {
    answer(true);

    final imported = await SupabaseSalesImportRepository(client)
        .weekImported(DateTime.utc(2026, 11, 30, 12).toLocal());

    expect(jsonDecode(requests.single.body), {
      'p_reference': '2026-11-30T12:00:00.000Z',
    });
    expect(imported, isTrue);
  });
}
