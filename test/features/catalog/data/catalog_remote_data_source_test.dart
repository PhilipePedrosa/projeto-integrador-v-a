import 'package:conecta/features/catalog/data/catalog_remote_data_source.dart';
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
            '[{"id": "a", "updated_at": "2026-10-27T12:00:00+00:00"}]',
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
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
}
