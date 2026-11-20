import 'dart:async';
import 'dart:convert';

import 'package:conecta/features/redemption/data/supabase_redemption_repository.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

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

const receipt = {
  'status': 'completed',
  'number': 412,
  'completed_at': '2026-10-17T17:32:00+00:00',
  'customer': 'Maria S.',
  'operator': 'João P.',
  'items': [
    {'description': 'Lavagem simples', 'quantity': 1, 'points': 80},
  ],
  'total': 80,
};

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

  test(
    'hears the pending redemptions that reach the customer (sd22)',
    () async {
      final query = MockQueryBuilder();
      final stream = FakeStreamFilterBuilder();
      when(() => client.from('redemptions')).thenAnswer((_) => query);
      when(() => query.stream(primaryKey: ['id'])).thenAnswer((_) => stream);

      final ids = <String>[];
      final subscription = SupabaseRedemptionRepository(client)
          .watchIncoming()
          .listen(ids.add);
      stream.rows
        ..add([])
        ..add([
          {'id': 'redemption-1', 'status': 1},
        ])
        ..add([
          {'id': 'redemption-1', 'status': 1},
          {'id': 'redemption-2', 'status': 1},
        ]);
      await pumpEventQueue();
      await subscription.cancel();

      expect(stream.filters, [('status', 1)]);
      expect(ids, ['redemption-1', 'redemption-2']);
    },
  );

  test('loads the request with the operator, the items, the total and the '
      'balance (T22)', () async {
    answer({
      'id': 'redemption-1',
      'operator': 'João P.',
      'items': [
        {'description': 'Lavagem simples', 'quantity': 1, 'points': 80},
      ],
      'total': 80,
      'balance': 248.5,
    });

    final incoming = await SupabaseRedemptionRepository(client)
        .incomingRedemption('redemption-1');

    expect(requests.single.url.path, '/rest/v1/rpc/redemption_request');
    expect(jsonDecode(requests.single.body), {'p_id': 'redemption-1'});
    expect(incoming.operatorName, 'João P.');
    expect(incoming.items.single.description, 'Lavagem simples');
    expect(incoming.items.single.quantity, 1);
    expect(incoming.items.single.points, Decimal.fromInt(80));
    expect(incoming.total, Decimal.fromInt(80));
    expect(incoming.balance, Decimal.parse('248.5'));
  });

  test('confirms the redemption and reads the receipt (sd22)', () async {
    answer(receipt);

    final result = await SupabaseRedemptionRepository(client)
        .confirmRedemption('redemption-1');

    expect(requests.single.url.path, '/rest/v1/rpc/confirm_redemption');
    final completed = (result as Completed).receipt;
    expect(completed.number, 412);
    expect(completed.completedAt, DateTime.utc(2026, 10, 17, 17, 32));
    expect(completed.customerName, 'Maria S.');
    expect(completed.operatorName, 'João P.');
    expect(completed.total, Decimal.fromInt(80));
  });

  test('reads the reason of a redemption not completed (RN41)', () async {
    answer({'status': 'not_completed', 'reason': 'insufficient_points'});

    final result = await SupabaseRedemptionRepository(client)
        .confirmRedemption('redemption-1');

    expect((result as NotCompleted).reason, 'insufficient_points');
  });

  test('refuses the redemption', () async {
    answer(null);

    await SupabaseRedemptionRepository(client).refuseRedemption('redemption-1');

    expect(requests.single.url.path, '/rest/v1/rpc/refuse_redemption');
    expect(jsonDecode(requests.single.body), {'p_id': 'redemption-1'});
  });

  test('reads the receipt for the operator (RF31)', () async {
    answer(receipt);

    final read = await SupabaseRedemptionRepository(client)
        .receipt('redemption-1');

    expect(requests.single.url.path, '/rest/v1/rpc/redemption_receipt');
    expect(read.number, 412);
  });

  test('lists the redemptions of the operator today (RN39)', () async {
    answer([
      {
        'id': 'redemption-1',
        'customer': 'Maria S.',
        'total': 80,
        'items': 'Lavagem simples',
        'completed_at': '2026-11-27T17:32:00+00:00',
      },
    ]);

    final todays = await SupabaseRedemptionRepository(client)
        .myRedemptionsToday();

    expect(requests.single.url.path, '/rest/v1/rpc/my_redemptions_today');
    expect(todays.single.customerName, 'Maria S.');
    expect(todays.single.total, Decimal.fromInt(80));
    expect(todays.single.items, 'Lavagem simples');
    expect(todays.single.completedAt, DateTime.utc(2026, 11, 27, 17, 32));
  });
}
