import 'dart:convert';

import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/redemption/data/supabase_operator_access.dart';
import 'package:conecta/features/redemption/domain/operator_access_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../support/access_fakes.dart';
import '../../../support/redemption_fakes.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

class MockAdminApi extends Mock implements GoTrueAdminApi {}

void main() {
  const proof = NetworkProof(nonce: '1700000000000.abc', signature: 'f00d');

  late MockSupabaseClient client;
  late MockFunctionsClient functions;
  late List<http.Request> requests;
  late SupabaseOperatorAccess access;

  setUp(() {
    client = MockSupabaseClient();
    functions = MockFunctionsClient();
    requests = [];
    when(() => client.functions).thenReturn(functions);
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        httpClient: MockClient((request) async {
          requests.add(request);

          return http.Response(
            jsonEncode([
              {'id': 'op-ana', 'username': 'ana.lima', 'name': 'Ana Lima'},
            ]),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    access = SupabaseOperatorAccess(client, FakeStationNetworkVerifier(proof));
  });

  void answer({int status = 200, Map<String, Object?>? data}) {
    final call = when(
      () => functions.invoke('authenticate', body: any(named: 'body')),
    );

    if (status == 200) {
      call.thenAnswer((_) async => FunctionResponse(status: 200, data: data));
    } else {
      call.thenThrow(FunctionException(status: status, details: data));
    }
  }

  test('lists the operators of the redemption (RN22)', () async {
    final operators = await access.activeOperators();

    expect(requests.single.url.path, '/rest/v1/rpc/redemption_operators');
    expect(operators.single.id, 'op-ana');
    expect(operators.single.username, 'ana.lima');
    expect(operators.single.name, 'Ana Lima');
    expect(operators.single.accessToken, isNull);
  });

  test('authenticates the other operator on the station network without '
      'replacing the signed in session (sd19)', () async {
    answer(data: {'role': 3, 'access_token': 'other-token'});

    final chosen = await access.authenticate(joao, '654321');

    final body =
        verify(
              () => functions.invoke(
                'authenticate',
                body: captureAny(named: 'body'),
              ),
            ).captured.single
            as Map<String, Object?>;

    expect(body, {
      'identifier': 'joao.frentista',
      'password': '654321',
      'proof': {'nonce': proof.nonce, 'signature': proof.signature},
    });
    expect(chosen.accessToken, 'other-token');
    verifyNever(() => client.auth);
  });

  test('tells the wrong password', () async {
    answer(status: 401, data: {'reason': 'invalid_credentials'});

    await expectLater(
      access.authenticate(joao, '000000'),
      throwsA(isA<WrongOperatorPassword>()),
    );
  });

  test('tells until when the operator is locked', () async {
    answer(status: 423, data: {'locked_until': '2026-11-24T17:32:00.000Z'});

    await expectLater(
      access.authenticate(joao, '000000'),
      throwsA(
        isA<OperatorLocked>().having(
          (error) => error.until,
          'until',
          DateTime.utc(2026, 11, 24, 17, 32),
        ),
      ),
    );
  });

  test('refuses an operator that the server does not accept', () async {
    answer(status: 403, data: {'reason': 'outside_station_network'});

    await expectLater(
      access.authenticate(joao, '654321'),
      throwsA(isA<OperatorRefused>()),
    );
  });

  test('refuses an account that is not an operator', () async {
    answer(data: {'role': 4, 'access_token': 'customer-token'});

    await expectLater(
      access.authenticate(joao, '654321'),
      throwsA(isA<OperatorRefused>()),
    );
  });

  test(
    'ends the session of the operator when the redemption ends (RN21)',
    () async {
      final auth = MockGoTrueClient();
      final admin = MockAdminApi();
      when(() => client.auth).thenReturn(auth);
      when(() => auth.admin).thenReturn(admin);
      when(() => admin.signOut('token-of-ana', scope: SignOutScope.local))
          .thenAnswer((_) async {});

      await access.release(ana.withAccessToken('token-of-ana'));

      verify(() => admin.signOut('token-of-ana', scope: SignOutScope.local))
          .called(1);
    },
  );
}
