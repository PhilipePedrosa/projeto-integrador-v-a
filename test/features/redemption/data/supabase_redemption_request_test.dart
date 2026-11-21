import 'dart:async';
import 'dart:convert';

import 'package:conecta/features/redemption/data/supabase_redemption_repository.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

import '../../../support/catalog_fakes.dart';
import '../../../support/redemption_fakes.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockQueryBuilder extends Mock implements SupabaseQueryBuilder {}

class FakeStreamFilterBuilder extends Fake
    implements SupabaseStreamFilterBuilder {
  final rows = StreamController<List<Map<String, dynamic>>>();
  final filters = <(String, Object)>[];

  @override
  SupabaseStreamFilterBuilder eq(String column, Object value) {
    filters.add((column, value));

    return this;
  }

  @override
  StreamSubscription<List<Map<String, dynamic>>> listen(
    void Function(List<Map<String, dynamic>> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return rows.stream.listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

void main() {
  late MockSupabaseClient client;
  late List<http.Request> requests;

  setUp(() {
    client = MockSupabaseClient();
    requests = [];
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        headers: {'apikey': 'publishable', 'Authorization': 'Bearer signed-in'},
        httpClient: MockClient((request) async {
          requests.add(request);

          return http.Response(
            jsonEncode('redemption-1'),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  });

  final cart = const RedemptionCart()
      .withQuantity(product('Lavagem simples', '80'), 2)
      .toggle(gasolineDiscount);

  test(
    'requests the redemption with the products and the discounts (sd20)',
    () async {
      final id = await SupabaseRedemptionRepository(client)
          .requestRedemption(joao, mariaToken, cart);

      expect(requests.single.url.path, '/rest/v1/rpc/request_redemption');
      expect(jsonDecode(requests.single.body), {
        'p_token': mariaToken,
        'p_items': [
          {'product_id': 'id-Lavagem simples', 'quantity': 2},
          {'discount_id': 'discount-1'},
        ],
      });
      expect(requests.single.headers['Authorization'], 'Bearer signed-in');
      expect(id, 'redemption-1');
    },
  );

  test('requests in the name of the other operator with the access of that '
      'operator (HU33 criterion 2)', () async {
    await SupabaseRedemptionRepository(client).requestRedemption(
      joao.withAccessToken('token-of-joao'),
      mariaToken,
      cart,
    );

    expect(requests.single.headers['Authorization'], 'Bearer token-of-joao');
    expect(requests.single.headers['apikey'], 'publishable');
  });

  test('tells that the customer left the screen of the redemption', () async {
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        httpClient: MockClient(
          (request) async => http.Response(
            jsonEncode({
              'code': 'P0002',
              'message':
                  'the customer is no longer in the screen of the redemption',
            }),
            400,
            request: request,
            headers: {'content-type': 'application/json'},
          ),
        ),
      ),
    );

    await expectLater(
      SupabaseRedemptionRepository(client)
          .requestRedemption(joao, mariaToken, cart),
      throwsA(isA<CustomerGone>()),
    );
  });

  test('cancels the redemption (sd24)', () async {
    await SupabaseRedemptionRepository(
      client,
    ).cancelRedemption(joao.withAccessToken('token-of-joao'), 'redemption-1');

    expect(requests.single.url.path, '/rest/v1/rpc/cancel_redemption');
    expect(jsonDecode(requests.single.body), {'p_id': 'redemption-1'});
    expect(requests.single.headers['Authorization'], 'Bearer token-of-joao');
  });

  test('follows the status and the reason of the redemption by the Realtime '
      '(RNF21)', () async {
    final query = MockQueryBuilder();
    final stream = FakeStreamFilterBuilder();
    when(() => client.from('redemptions')).thenAnswer((_) => query);
    when(() => query.stream(primaryKey: ['id'])).thenAnswer((_) => stream);

    final outcomes = <RedemptionOutcome>[];
    final subscription = SupabaseRedemptionRepository(client)
        .watchRedemption('redemption-1')
        .listen(outcomes.add);
    stream.rows
      ..add([])
      ..add([
        {'id': 'redemption-1', 'status': 1, 'reason': null},
      ])
      ..add([
        {'id': 'redemption-1', 'status': 3, 'reason': 'insufficient_points'},
      ]);
    await pumpEventQueue();
    await subscription.cancel();

    expect(stream.filters, [('id', 'redemption-1')]);
    expect(outcomes, [
      const RedemptionOutcome(status: RedemptionStatus.pending),
      const RedemptionOutcome(
        status: RedemptionStatus.notCompleted,
        reason: 'insufficient_points',
      ),
    ]);
  });
}
