import 'dart:async';
import 'dart:convert';

import 'package:conecta/features/hot_petro_mode/data/supabase_hot_petro_mode_repository.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
        httpClient: MockClient((request) async {
          requests.add(request);

          return http.Response(
            jsonEncode([
              {
                'completed_at': '2026-12-01T17:32:00+00:00',
                'customer': 'Ricardo A.',
                'points': 30,
                'operator': 'Ana L.',
              },
            ]),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  });

  test('reads the redemptions of the day (HU34 criterion 1)', () async {
    final redemptions = await SupabaseHotPetroModeRepository(client).todays();

    expect(requests.single.url.path, '/rest/v1/rpc/todays_redemptions');
    expect(redemptions.single.completedAt, DateTime.utc(2026, 12, 1, 17, 32));
    expect(redemptions.single.customerName, 'Ricardo A.');
    expect(redemptions.single.points, Decimal.fromInt(30));
    expect(redemptions.single.operatorName, 'Ana L.');
  });

  test(
    'hears the completed redemptions in real time (HU34 criterion 2)',
    () async {
      final query = MockQueryBuilder();
      final stream = FakeStreamFilterBuilder();
      when(() => client.from('redemptions')).thenAnswer((_) => query);
      when(() => query.stream(primaryKey: ['id'])).thenAnswer((_) => stream);

      var changes = 0;
      final subscription = SupabaseHotPetroModeRepository(client)
          .changes()
          .listen((_) => changes++);
      stream.rows
        ..add([])
        ..add([
          {'id': 'redemption-1', 'status': 2},
        ]);
      await pumpEventQueue();
      await subscription.cancel();

      expect(stream.filters, [('status', 2)]);
      expect(changes, 2);
    },
  );
}
