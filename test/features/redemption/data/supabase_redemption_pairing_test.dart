import 'dart:async';
import 'dart:convert';

import 'package:conecta/features/redemption/data/supabase_redemption_repository.dart';
import 'package:conecta/features/redemption/domain/presence_pairing.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;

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

  void answer({int status = 200, Object? body}) {
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        headers: {'apikey': 'publishable', 'Authorization': 'Bearer signed-in'},
        httpClient: MockClient((request) async {
          requests.add(request);

          return http.Response(
            jsonEncode(body),
            status,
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
    answer();
  });

  SupabaseRedemptionRepository repository() {
    return SupabaseRedemptionRepository(client);
  }

  test('pairs with the customer in the name of the operator (sd47, HU38 '
      'criterion 3)', () async {
    await repository().pairPresence(
      joao.withAccessToken('token-of-joao'),
      mariaToken,
    );

    expect(requests.single.url.path, '/rest/v1/rpc/pair_presence');
    expect(jsonDecode(requests.single.body), {'p_token': mariaToken});
    expect(requests.single.headers['Authorization'], 'Bearer token-of-joao');
  });

  for (final (code, error, name) in [
    ('P0002', isA<CustomerGone>(), 'left the screen'),
    ('P0003', isA<CustomerBusy>(), 'is with another operator'),
  ]) {
    test(
      'tells that the customer $name when pairing (HU38 criterion 5)',
      () async {
        answer(status: 400, body: {'code': code, 'message': name});

        await expectLater(
          repository().pairPresence(joao, mariaToken),
          throwsA(error),
        );
      },
    );
  }

  test('tells that the operator is not paired when sending the order '
      '(HU38 criterion 9)', () async {
    answer(
      status: 400,
      body: {'code': 'P0003', 'message': 'only the paired operator sends'},
    );

    await expectLater(
      repository().requestRedemption(joao, mariaToken),
      throwsA(isA<NotPaired>()),
    );
  });

  test('undoes and renews the pairing in the name of the operator (HU38 '
      'criteria 7 and 8)', () async {
    final operator = joao.withAccessToken('token-of-joao');

    await repository().touchPairing(operator, mariaToken);
    await repository().unpairPresence(operator, mariaToken);

    expect(requests.map((request) => request.url.path), [
      '/rest/v1/rpc/touch_pairing',
      '/rest/v1/rpc/unpair_presence',
    ]);
    for (final request in requests) {
      expect(jsonDecode(request.body), {'p_token': mariaToken});
      expect(request.headers['Authorization'], 'Bearer token-of-joao');
    }
  });

  test('confirms, releases and renews the presence of the customer (HU38 '
      'criteria 4 and 8)', () async {
    await repository().acknowledgePairing();
    await repository().releasePairing();
    await repository().touchPresence();

    expect(requests.map((request) => request.url.path), [
      '/rest/v1/rpc/acknowledge_pairing',
      '/rest/v1/rpc/release_pairing',
      '/rest/v1/rpc/touch_presence',
    ]);
  });

  test('sends the requests that nobody waits for, as the heartbeats and the '
      'confirmation of the pairing (HU38 criteria 4, 7 and 8)', () async {
    final operator = joao.withAccessToken('token-of-joao');

    unawaited(repository().touchPairing(operator, mariaToken));
    unawaited(repository().unpairPresence(operator, mariaToken));
    unawaited(repository().acknowledgePairing());
    unawaited(repository().releasePairing());
    unawaited(repository().touchPresence());
    unawaited(repository().withdrawPresence());
    unawaited(repository().cancelRedemption(operator, 'redemption-1'));
    unawaited(repository().refuseRedemption('redemption-1'));
    await pumpEventQueue();

    expect(requests.map((request) => request.url.path), [
      '/rest/v1/rpc/touch_pairing',
      '/rest/v1/rpc/unpair_presence',
      '/rest/v1/rpc/acknowledge_pairing',
      '/rest/v1/rpc/release_pairing',
      '/rest/v1/rpc/touch_presence',
      '/rest/v1/rpc/withdraw_presence',
      '/rest/v1/rpc/cancel_redemption',
      '/rest/v1/rpc/refuse_redemption',
    ]);
  });

  test('follows the pairing of the presence by the Realtime (RNF21)', () async {
    final query = MockQueryBuilder();
    final stream = FakeStreamFilterBuilder();
    when(() => client.from('redemption_presences')).thenAnswer((_) => query);
    when(() => query.stream(primaryKey: ['token'])).thenAnswer((_) => stream);

    final pairings = <PresencePairing?>[];
    final subscription = repository()
        .watchPresence(mariaToken)
        .listen(pairings.add);
    stream.rows
      ..add([
        {
          'token': mariaToken,
          'operator_id': null,
          'operator_name': null,
          'acknowledged_at': null,
          'requested_at': null,
          'customer_seen_at': '2026-11-25T12:00:00Z',
          'operator_seen_at': null,
        },
      ])
      ..add([
        {
          'token': mariaToken,
          'operator_id': 'op-joao',
          'operator_name': 'João P.',
          'acknowledged_at': '2026-11-25T12:00:02Z',
          'requested_at': '2026-11-25T12:00:05Z',
          'customer_seen_at': '2026-11-25T12:00:03Z',
          'operator_seen_at': '2026-11-25T12:00:04Z',
        },
      ])
      ..add([]);
    await pumpEventQueue();
    await subscription.cancel();

    expect(stream.filters, [('token', mariaToken)]);
    expect(pairings[0]!.isPaired, isFalse);
    expect(pairings[0]!.customerSeenAt, DateTime.utc(2026, 11, 25, 12));
    expect(pairings[1]!.operatorId, 'op-joao');
    expect(pairings[1]!.operatorName, 'João P.');
    expect(pairings[1]!.acknowledged, isTrue);
    expect(pairings[1]!.requested, isTrue);
    expect(pairings[1]!.operatorSeenAt, DateTime.utc(2026, 11, 25, 12, 0, 4));
    expect(pairings[2], isNull);
  });
}
