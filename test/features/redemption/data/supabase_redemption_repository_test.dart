import 'dart:convert';

import 'package:conecta/features/redemption/data/supabase_redemption_repository.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/redemption_fakes.dart';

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

  test('publishes the presence of the customer with the order '
      '(sd18, HU37 criterion 4)', () async {
    answer({
      'token': '0123456789abcdef01234567',
      'name': 'Maria S.',
      'points': 248.5,
    });

    final presence = await SupabaseRedemptionRepository(client).publishPresence(
      const RedemptionCart()
          .withQuantity(product('Lavagem simples', '80'), 2)
          .toggle(gasolineDiscount),
    );

    expect(requests.single.url.path, '/rest/v1/rpc/publish_presence');
    expect(jsonDecode(requests.single.body), {
      'p_items': [
        {'product_id': 'id-Lavagem simples', 'quantity': 2},
        {'discount_id': 'discount-1'},
      ],
    });
    expect(presence.token, '0123456789abcdef01234567');
    expect(presence.customerName, 'Maria S.');
    expect(presence.points, Decimal.parse('248.5'));
  });

  test('withdraws the presence of the customer (HU29 criterion 2)', () async {
    answer(null);

    await SupabaseRedemptionRepository(client).withdrawPresence();

    expect(requests.single.url.path, '/rest/v1/rpc/withdraw_presence');
  });
}
