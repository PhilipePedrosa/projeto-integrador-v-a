import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/data/supabase_auth_repository.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

class MockGoTrueClient extends Mock implements GoTrueClient {}

void main() {
  late MockSupabaseClient client;
  late MockFunctionsClient functions;
  late MockGoTrueClient auth;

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
      call.thenAnswer((_) async => outcome as FunctionResponse);
    }
  }

  Future<void> signIn() {
    return SupabaseAuthRepository(client)
        .signIn(Cpf('529.982.247-25'), Password.create('482915'));
  }

  test('sends the document digits and the password to authenticate', () async {
    respondWith(
      FunctionResponse(
        status: 200,
        data: {
          'user_id': 'customer-1',
          'role': 4,
          'temporary_password': false,
          'access_token': 'access',
          'refresh_token': 'refresh',
        },
      ),
    );

    final session = await SupabaseAuthRepository(client)
        .signIn(Cpf('529.982.247-25'), Password.create('482915'));

    verify(
      () => functions.invoke(
        'authenticate',
        body: {'identifier': '52998224725', 'password': '482915'},
      ),
    ).called(1);
    verify(() => auth.setSession('refresh')).called(1);
    expect(session.userId, 'customer-1');
    expect(session.role, Role.customer);
  });

  test('maps each role code to its role', () async {
    final roles = <Role>[];

    for (final code in [1, 2, 3, 4, 5]) {
      respondWith(
        FunctionResponse(
          status: 200,
          data: {
            'user_id': 'user',
            'role': code,
            'temporary_password': false,
            'access_token': 'access',
            'refresh_token': 'refresh',
          },
        ),
      );
      roles.add(
        (await SupabaseAuthRepository(
          client,
        ).signIn(Cpf('52998224725'), Password.create('482915'))).role,
      );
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

    await expectLater(signIn(), throwsA(isA<InvalidCredentials>()));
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
      signIn(),
      throwsA(
        isA<SignInLocked>().having(
          (lock) => lock.until,
          'until',
          DateTime.utc(2026, 10, 21, 22, 15),
        ),
      ),
    );
  });

  test('ends the session in Supabase Auth', () async {
    when(() => auth.signOut()).thenAnswer((_) async {});

    await SupabaseAuthRepository(client).signOut();

    verify(() => auth.signOut()).called(1);
  });

  test('passes on the other failures', () async {
    respondWith(const FunctionException(status: 500));

    await expectLater(signIn(), throwsA(isA<FunctionException>()));
  });
}
