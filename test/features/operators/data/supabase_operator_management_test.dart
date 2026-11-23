import 'dart:convert';

import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/data/supabase_operator_repository.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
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
    respondWith(200, [
      {
        'id': 'op-1',
        'username': 'joao.frentista',
        'name': 'João Pereira',
        'cpf': '11144477735',
        'role': 3,
        'active': true,
        'temporary_password': false,
        'created_at': '2026-09-05T12:00:00+00:00',
      },
    ]);
  });

  test(
    'lists the operators of the chosen situation (HU21 criterion 1)',
    () async {
      final operators = await SupabaseOperatorRepository(client)
          .list(active: false);

      expect(requests.single.url.path, '/rest/v1/rpc/list_operators');
      expect(jsonDecode(requests.single.body), {'p_active': false});
      expect(operators.single.id, 'op-1');
      expect(operators.single.username, 'joao.frentista');
      expect(operators.single.name, 'João Pereira');
      expect(operators.single.cpf.value, '11144477735');
      expect(operators.single.role, Role.attendant);
      expect(operators.single.active, isTrue);
      expect(operators.single.temporaryPassword, isFalse);
      expect(operators.single.createdAt, DateTime.utc(2026, 9, 5, 12));
    },
  );

  test('changes the name and the role of an operator (RF38)', () async {
    respondWith(200, null);

    await SupabaseOperatorRepository(client)
        .update('op-1', name: 'João P. Pereira', role: Role.admin);

    expect(requests.single.url.path, '/rest/v1/rpc/update_operator');
    expect(jsonDecode(requests.single.body), {
      'p_id': 'op-1',
      'p_name': 'João P. Pereira',
      'p_role': 2,
    });
  });

  test('inactivates and reactivates an operator (RF39)', () async {
    respondWith(200, null);

    await SupabaseOperatorRepository(client).setActive('op-1', active: false);

    expect(requests.single.url.path, '/rest/v1/rpc/set_operator_active');
    expect(jsonDecode(requests.single.body), {
      'p_id': 'op-1',
      'p_active': false,
    });
  });

  test('resets the password of an operator (HU22 criterion 1)', () async {
    respondWith(200, '123123');

    final password = await SupabaseOperatorRepository(client)
        .resetPassword('op-1');

    expect(requests.single.url.path, '/rest/v1/rpc/reset_operator_password');
    expect(jsonDecode(requests.single.body), {'p_id': 'op-1'});
    expect(password, '123123');
  });

  test('tells that an administrator does not change the own access', () async {
    respondWith(400, {
      'code': '22023',
      'message': 'an administrator does not change the own access',
    });

    await expectLater(
      SupabaseOperatorRepository(client).setActive('me', active: false),
      throwsA(isA<OwnAccessUnchangeable>()),
    );
    await expectLater(
      SupabaseOperatorRepository(client)
          .update('me', name: 'Ana', role: Role.attendant),
      throwsA(isA<OwnAccessUnchangeable>()),
    );
    await expectLater(
      SupabaseOperatorRepository(client).resetPassword('me'),
      throwsA(isA<OwnAccessUnchangeable>()),
    );
  });

  test('passes on any other failure of the server', () async {
    respondWith(500, {'code': 'XX000', 'message': 'boom'});

    await expectLater(
      SupabaseOperatorRepository(client).setActive('op-1', active: true),
      throwsA(isA<PostgrestException>()),
    );
  });
}
