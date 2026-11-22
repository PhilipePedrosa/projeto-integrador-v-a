import 'dart:convert';

import 'package:conecta/features/customer_account/data/supabase_customer_repository.dart';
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

  test('reads the current choice about the promotions', () async {
    respondWith(true);

    final granted = await SupabaseCustomerRepository(client).marketingConsent();

    expect(requests.single.url.path, '/rest/v1/rpc/marketing_consent');
    expect(granted, isTrue);
  });

  test('records the choice about the promotions (HU11)', () async {
    respondWith(null);

    await SupabaseCustomerRepository(client)
        .recordMarketingConsent(granted: false);

    expect(requests.single.url.path, '/rest/v1/rpc/set_marketing_consent');
    expect(jsonDecode(requests.single.body), {'p_granted': false});
  });
}
