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

  test('identifies the customer with the order that the customer built '
      '(sd21, HU37 criterion 5)', () async {
    answer({
      'name': 'Maria S.',
      'items': [
        {'description': 'Lavagem simples', 'quantity': 2, 'points': 80},
        {
          'description': 'Desconto de R\$ 20,00, gasolina comum',
          'quantity': 1,
          'points': 0,
        },
      ],
      'total': 160,
    });

    final customer = await SupabaseRedemptionRepository(client)
        .identifyPresence('aaaaaaaaaaaaaaaaaaaaaaaa');

    expect(requests.single.url.path, '/rest/v1/rpc/identify_presence');
    expect(jsonDecode(requests.single.body), {
      'p_token': 'aaaaaaaaaaaaaaaaaaaaaaaa',
    });
    expect(customer!.name, 'Maria S.');
    expect(customer.items, hasLength(2));
    expect(customer.items.first.description, 'Lavagem simples');
    expect(customer.items.first.quantity, 2);
    expect(customer.items.first.points, Decimal.fromInt(80));
    expect(customer.items.last.isDiscount, isTrue);
    expect(customer.total, Decimal.fromInt(160));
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
