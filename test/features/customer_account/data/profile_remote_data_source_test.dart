import 'dart:convert';

import 'package:conecta/features/customer_account/data/profile_remote_data_source.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  late MockSupabaseClient client;
  late List<http.Request> requests;

  void respondWith(int status, Object? body) {
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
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
  });

  test('reads the profile changed since the last synchronization', () async {
    respondWith(200, <Object?>[]);

    await ProfileRemoteDataSource(client).changedSince(
      'profiles',
      DateTime.utc(2026, 11, 30, 19),
      offset: 0,
      limit: 50,
    );

    final url = requests.single.url;

    expect(url.path, '/rest/v1/profiles');
    expect(
      url.queryParameters['select'],
      'id:user_id,person_type,name,last_name,legal_name,trade_name,'
      'registration_status,phone,email,postal_code,street,district,city,'
      'state,updated_at',
    );
    expect(url.queryParameters['updated_at'], 'gt.2026-11-30T19:00:00.000Z');
  });

  test('reads the document and the date of the account', () async {
    respondWith(200, <Object?>[]);

    await ProfileRemoteDataSource(client)
        .changedSince('users', null, offset: 0, limit: 50);

    expect(requests.single.url.path, '/rest/v1/users');
    expect(
      requests.single.url.queryParameters['select'],
      'id,identifier,created_at,updated_at',
    );
  });

  test('sends the changes of the profile (HU10 criterion 1)', () async {
    respondWith(200, null);
    final changes = {'p_phone': '62988887777', 'p_email': 'maria@example.com'};

    await ProfileRemoteDataSource(client).updateProfile(changes);

    expect(requests.single.url.path, '/rest/v1/rpc/update_customer_profile');
    expect(jsonDecode(requests.single.body), changes);
  });

  test('tells that the e-mail belongs to another account', () async {
    respondWith(409, {'code': '23505', 'message': 'duplicate key'});

    await expectLater(
      ProfileRemoteDataSource(client).updateProfile({'p_email': 'x@y.com'}),
      throwsA(isA<EmailAlreadyInUse>()),
    );
  });
}
