import 'package:conecta/features/wallet/data/wallet_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  late MockSupabaseClient client;
  late List<Uri> requests;

  setUp(() {
    client = MockSupabaseClient();
    requests = [];
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        httpClient: MockClient((request) async {
          requests.add(request.url);

          return http.Response(
            '[{"id": "a", "updated_at": "2026-11-09T12:00:00+00:00"}]',
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  });

  Future<Map<String, String>> query(String table, {DateTime? since}) async {
    await WalletRemoteDataSource(client)
        .changedSince(table, since, offset: 50, limit: 50);

    return requests.single.queryParameters;
  }

  test('asks for the history changed since the last synchronization, in '
      'order and by page (sd16, RNF20)', () async {
    final parameters = await query(
      'wallet_transactions',
      since: DateTime.utc(2026, 11, 9, 9),
    );

    expect(requests.single.path, '/rest/v1/wallet_transactions');
    expect(parameters, {
      'select': '*',
      'updated_at': 'gt.2026-11-09T09:00:00.000Z',
      'order': 'updated_at.asc.nullslast,id.asc.nullslast',
      'offset': '50',
      'limit': '50',
    });
  });

  test('names the user of the wallet as the id of the cached record', () async {
    final parameters = await query('wallets');

    expect(parameters['select'], 'id:user_id,points,updated_at');
    expect(
      parameters['order'],
      'updated_at.asc.nullslast,user_id.asc.nullslast',
    );
    expect(parameters.containsKey('updated_at'), isFalse);
  });

  test('names the fuel as the id of the cached liters', () async {
    final parameters = await query('wallet_fuel_volumes');

    expect(parameters['select'], 'id:fuel_id,liters,updated_at');
    expect(
      parameters['order'],
      'updated_at.asc.nullslast,fuel_id.asc.nullslast',
    );
  });

  test(
    'names the sale number as the id of the cached refueling (HU14)',
    () async {
      final parameters = await query('refuelings');

      expect(
        parameters['select'],
        'id:sale_number,sold_at,fuel_id,liters,amount,unit_price,points,'
        'credited_at,updated_at',
      );
      expect(
        parameters['order'],
        'updated_at.asc.nullslast,sale_number.asc.nullslast',
      );
    },
  );
}
