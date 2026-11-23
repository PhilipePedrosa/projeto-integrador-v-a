import 'dart:convert';

import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/data/supabase_auth_repository.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

Map<String, Object?> success({
  int role = 4,
  String? credential,
  bool temporaryPassword = false,
}) {
  return {
    'user_id': 'user-1',
    'role': role,
    'temporary_password': temporaryPassword,
    'access_token': 'access',
    'refresh_token': 'refresh',
    'credential': credential,
  };
}

String token(Map<String, Object?> claims) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

  return '${part({'alg': 'HS256'})}.${part(claims)}.signature';
}

supabase.Session authSession(Map<String, Object?> claims) {
  return supabase.Session(
    accessToken: token(claims),
    tokenType: 'bearer',
    user: User(
      id: 'user-1',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: '2026-10-23T22:00:00Z',
    ),
  );
}

void main() {
  late MockSupabaseClient client;
  late MockFunctionsClient functions;
  late MockGoTrueClient auth;
  const password = '482915';

  setUp(() {
    client = MockSupabaseClient();
    functions = MockFunctionsClient();
    auth = MockGoTrueClient();
    when(() => client.functions).thenReturn(functions);
    when(() => client.auth).thenReturn(auth);
    when(() => auth.setSession(any())).thenAnswer((_) async => AuthResponse());
  });

  void respondWith(Object outcome) {
    final call = when(
      () => functions.invoke('authenticate', body: any(named: 'body')),
    );

    if (outcome is FunctionException) {
      call.thenThrow(outcome);
    } else {
      call.thenAnswer(
        (_) async => FunctionResponse(
          status: 200,
          data: outcome as Map<String, Object?>,
        ),
      );
    }
  }

  SupabaseAuthRepository repository() => SupabaseAuthRepository(client);

  group('sign-in', () {
    test('sends the identifier and the password to authenticate and keeps '
        'the session', () async {
      respondWith(success());

      final outcome = await repository().signIn('52998224725', password);

      verify(
        () => functions.invoke(
          'authenticate',
          body: {'identifier': '52998224725', 'password': '482915'},
        ),
      ).called(1);
      verify(() => auth.setSession('refresh')).called(1);
      expect(outcome.session.userId, 'user-1');
      expect(outcome.session.role, Role.customer);
      expect(outcome.deviceCredential, isNull);
      expect(outcome.session.temporaryPassword, isFalse);
    });

    test('marks the session that still has the temporary password', () async {
      respondWith(success(role: 3, temporaryPassword: true));

      final outcome = await repository().signIn('ana', '123123');

      expect(outcome.session.temporaryPassword, isTrue);
    });

    test('sends the proof and the device credential of an operator', () async {
      respondWith(success(role: 2, credential: 'new-credential'));

      final outcome = await repository().signIn(
        'ana',
        password,
        proof: const NetworkProof(nonce: 'nonce', signature: 'signature'),
        deviceCredential: 'credential',
      );

      verify(
        () => functions.invoke(
          'authenticate',
          body: {
            'identifier': 'ana',
            'password': '482915',
            'proof': {'nonce': 'nonce', 'signature': 'signature'},
            'credential': 'credential',
          },
        ),
      ).called(1);
      expect(outcome.session.role, Role.admin);
      expect(outcome.deviceCredential, 'new-credential');
    });

    test('maps each role code to its role', () async {
      final roles = <Role>[];

      for (final code in [1, 2, 3, 4, 5]) {
        respondWith(success(role: code));
        roles.add((await repository().signIn('ana', password)).session.role);
      }

      expect(roles, Role.values);
    });

    test('reports wrong credentials', () async {
      respondWith(
        const FunctionException(
          status: 401,
          details: {'reason': 'invalid_credentials'},
        ),
      );

      await expectLater(
        repository().signIn('ana', password),
        throwsA(isA<InvalidCredentials>()),
      );
    });

    test('reports the lock with its end', () async {
      respondWith(
        const FunctionException(
          status: 423,
          details: {
            'reason': 'locked',
            'locked_until': '2026-10-21T22:15:00.000Z',
          },
        ),
      );

      await expectLater(
        repository().signIn('ana', password),
        throwsA(
          isA<SignInLocked>().having(
            (lock) => lock.until,
            'until',
            DateTime.utc(2026, 10, 21, 22, 15),
          ),
        ),
      );
    });

    test('reports a sign-in outside the station network (RN19A)', () async {
      respondWith(
        const FunctionException(
          status: 403,
          details: {'reason': 'outside_station_network'},
        ),
      );

      await expectLater(
        repository().signIn('ana', password),
        throwsA(isA<OutsideStationNetwork>()),
      );
    });

    test(
      'reports a role that does not sign in here as wrong credentials',
      () async {
        respondWith(
          const FunctionException(
            status: 403,
            details: {'reason': 'role_not_allowed'},
          ),
        );

        await expectLater(
          repository().signIn('ana', password),
          throwsA(isA<InvalidCredentials>()),
        );
      },
    );

    test('passes on the other failures', () async {
      respondWith(const FunctionException(status: 500));

      await expectLater(
        repository().signIn('ana', password),
        throwsA(isA<FunctionException>()),
      );
    });
  });

  group('current session', () {
    test('reads the role from the claim of the access token', () async {
      when(() => auth.currentSession)
          .thenReturn(authSession({'sub': 'user-1', 'user_role': 3}));

      final session = await repository().currentSession();

      expect(session?.userId, 'user-1');
      expect(session?.role, Role.attendant);
      expect(session?.temporaryPassword, isFalse);
    });

    test('reads the temporary password from its claim', () async {
      when(() => auth.currentSession).thenReturn(
        authSession({
          'sub': 'user-1',
          'user_role': 3,
          'temporary_password': true,
        }),
      );

      final session = await repository().currentSession();

      expect(session?.temporaryPassword, isTrue);
    });

    test(
      'has no session when nobody signed in or the token has no role',
      () async {
        when(() => auth.currentSession).thenReturn(null);

        expect(await repository().currentSession(), isNull);

        when(() => auth.currentSession)
            .thenReturn(authSession({'sub': 'user-1'}));

        expect(await repository().currentSession(), isNull);
      },
    );
  });

  group('password change', () {
    setUp(() {
      when(() => functions.invoke('change-password', body: any(named: 'body')))
          .thenAnswer((_) async => FunctionResponse(status: 204));
    });

    test('sends the new password to change-password and returns the renewed '
        'session (sd08)', () async {
      when(() => auth.refreshSession()).thenAnswer(
        (_) async => AuthResponse(
          session: authSession({
            'sub': 'user-1',
            'user_role': 3,
            'temporary_password': false,
          }),
        ),
      );

      final session = await repository().changePassword(
        Password.create('482915'),
      );

      verify(
        () => functions.invoke(
          'change-password',
          body: {'new_password': '482915'},
        ),
      ).called(1);
      expect(session.role, Role.attendant);
      expect(session.temporaryPassword, isFalse);
    });

    test('fails when the renewed session has no role', () async {
      when(() => auth.refreshSession()).thenAnswer((_) async => AuthResponse());

      await expectLater(
        repository().changePassword(Password.create('482915')),
        throwsStateError,
      );
    });
  });

  test(
    'ends the validations of the device and then the session (sd42)',
    () async {
      final calls = <String>[];

      when(() => auth.currentUser).thenReturn(authSession({}).user);
      when(() => client.rest).thenReturn(
        PostgrestClient(
          'https://station.test/rest/v1',
          httpClient: MockClient((request) async {
            calls.add('${request.method} ${request.url}');

            return http.Response('', 204, request: request);
          }),
        ),
      );
      when(() => auth.signOut()).thenAnswer((_) async => calls.add('sign out'));

      await repository().signOut();

      expect(calls, [
        'DELETE https://station.test/rest/v1/trusted_devices?user_id=eq.user-1',
        'sign out',
      ]);
    },
  );

  group('Hot Petro Mode', () {
    const proof = NetworkProof(nonce: 'nonce', signature: 'signature');

    test('asks for the session of the station with the proof and keeps it '
        '(HU34)', () async {
      when(
        () =>
            functions.invoke('enter-hot-petro-mode', body: any(named: 'body')),
      ).thenAnswer(
        (_) async => const FunctionResponse(
          status: 200,
          data: {
            'user_id': 'station-1',
            'access_token': 'access',
            'refresh_token': 'station-refresh',
          },
        ),
      );

      final session = await repository().enterHotPetroMode(proof);

      verify(
        () => functions.invoke(
          'enter-hot-petro-mode',
          body: {
            'proof': {'nonce': 'nonce', 'signature': 'signature'},
          },
        ),
      ).called(1);
      verify(() => auth.setSession('station-refresh')).called(1);
      expect(session.userId, 'station-1');
      expect(session.role, Role.station);
    });

    test('tells that the device is outside the station network', () async {
      when(
        () =>
            functions.invoke('enter-hot-petro-mode', body: any(named: 'body')),
      ).thenThrow(
        const FunctionException(
          status: 403,
          details: {'reason': 'outside_station_network'},
        ),
      );

      await expectLater(
        repository().enterHotPetroMode(proof),
        throwsA(isA<OutsideStationNetwork>()),
      );
    });
  });
}
