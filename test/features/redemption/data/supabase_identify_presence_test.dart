import 'dart:convert';

import 'package:conecta/features/redemption/data/supabase_redemption_repository.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

class MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  late MockSupabaseClient client;
  late List<http.Request> requests;

  void answer(Object? body) {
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

  test('identifies the customer with the available discounts (sd21)', () async {
    answer({
      'name': 'Maria S.',
      'discounts': [
        {
          'id': 'discount-1',
          'amount': 20,
          'fuel': 'Gasolina comum',
          'valid_until': '2026-11-16T02:59:00+00:00',
        },
      ],
    });

    final customer = await SupabaseRedemptionRepository(client)
        .identifyPresence('aaaaaaaaaaaaaaaaaaaaaaaa');

    expect(requests.single.url.path, '/rest/v1/rpc/identify_presence');
    expect(jsonDecode(requests.single.body), {
      'p_token': 'aaaaaaaaaaaaaaaaaaaaaaaa',
    });
    expect(customer!.name, 'Maria S.');
    expect(customer.discounts.single.id, 'discount-1');
    expect(customer.discounts.single.amount, Decimal.fromInt(20));
    expect(customer.discounts.single.fuelName, 'Gasolina comum');
    expect(
      customer.discounts.single.validUntil,
      DateTime.utc(2026, 11, 16, 2, 59),
    );
  });

  test('identifies nobody with an unknown identifier', () async {
    answer(null);

    expect(
      await SupabaseRedemptionRepository(client)
          .identifyPresence('cccccccccccccccccccccccc'),
      isNull,
    );
  });
}
