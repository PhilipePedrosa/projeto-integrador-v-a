import 'dart:convert';

import 'package:conecta/features/catalog/data/catalog_remote_data_source.dart';
import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  late MockSupabaseClient client;
  late List<Uri> requests;
  late List<http.Request> sent;

  void respondWith(int status, String body) {
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        httpClient: MockClient((request) async {
          requests.add(request.url);
          sent.add(request);

          return http.Response(
            body,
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
    sent = [];
    respondWith(
      200,
      '[{"id": "a", "updated_at": "2026-10-27T12:00:00+00:00"}]',
    );
  });

  test('asks for the records changed since the last synchronization, in '
      'order and by page (sd16)', () async {
    final rows = await CatalogRemoteDataSource(client).changedSince(
      'fuels',
      DateTime.utc(2026, 10, 27, 9),
      offset: 50,
      limit: 50,
    );

    expect(rows.single['id'], 'a');
    expect(requests.single.path, '/rest/v1/fuels');
    expect(requests.single.queryParameters, {
      'select': '*',
      'updated_at': 'gt.2026-10-27T09:00:00.000Z',
      'order': 'updated_at.asc.nullslast,id.asc.nullslast',
      'offset': '50',
      'limit': '50',
    });
  });

  test('asks for every record in the first synchronization', () async {
    await CatalogRemoteDataSource(client)
        .changedSince('fuels', null, offset: 0, limit: 50);

    expect(requests.single.queryParameters.containsKey('updated_at'), isFalse);
  });

  group('fuel management (sd33)', () {
    final draft = FuelDraft(
      id: 'id-gasoline',
      name: 'Gasolina comum',
      pricePerLiter: Decimal.parse('6.49'),
      pointsPerLiter: Decimal.parse('1.5'),
    );

    test('saves the fuel through save_fuel', () async {
      respondWith(200, '"id-gasoline"');

      await CatalogRemoteDataSource(client).saveFuel(draft);

      expect(sent.single.method, 'POST');
      expect(requests.single.path, '/rest/v1/rpc/save_fuel');
      expect(jsonDecode(sent.single.body), {
        'p_id': 'id-gasoline',
        'p_name': 'Gasolina comum',
        'p_price_per_liter': '6.49',
        'p_points_per_liter': '1.5',
      });
    });

    test('tells that the name belongs to another fuel', () async {
      respondWith(409, '{"code": "23505", "message": "duplicate key"}');

      await expectLater(
        CatalogRemoteDataSource(client).saveFuel(draft),
        throwsA(isA<DuplicatedFuelName>()),
      );
    });

    test('marks the fuel as deleted', () async {
      respondWith(204, '');

      await CatalogRemoteDataSource(client).deleteFuel('id-gasoline');

      expect(sent.single.method, 'PATCH');
      expect(requests.single.queryParameters, {'id': 'eq.id-gasoline'});
      expect((jsonDecode(sent.single.body) as Map<String, Object?>).keys, [
        'deleted_at',
      ]);
    });
  });
}
