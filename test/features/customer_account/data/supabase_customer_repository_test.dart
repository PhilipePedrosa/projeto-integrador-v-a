import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/customer_account/data/supabase_customer_repository.dart';
import 'package:conecta/features/customer_account/domain/company_data.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../support/customer_registrations.dart';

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
      () => functions.invoke('register-customer', body: any(named: 'body')),
    );

    if (outcome is FunctionException) {
      call.thenThrow(outcome);
    } else {
      call.thenAnswer((_) async => outcome as FunctionResponse);
    }
  }

  test('sends the registration to the register-customer function', () async {
    respondWith(
      const FunctionResponse(
        status: 201,
        data: {'user_id': 'new-user', 'refresh_token': 'refresh'},
      ),
    );

    await SupabaseCustomerRepository(client).register(sampleRegistration());

    final body =
        verify(
              () => functions.invoke(
                'register-customer',
                body: captureAny(named: 'body'),
              ),
            ).captured.single
            as Map<String, Object?>;

    expect(body, {
      'cpf': '52998224725',
      'name': 'Maria',
      'last_name': 'Souza',
      'phone': '62999998888',
      'email': 'maria@example.com',
      'postal_code': '74000000',
      'street': 'Avenida Goiás',
      'district': 'Setor Central',
      'city': 'Goiânia',
      'state': 'GO',
      'password': '482915',
      'terms_version': '1.0',
      'marketing_consent': false,
    });
  });

  Future<Map<String, Object?>> sentBody(
    CustomerRegistration registration,
  ) async {
    respondWith(
      const FunctionResponse(
        status: 201,
        data: {'user_id': 'new-user', 'refresh_token': 'refresh'},
      ),
    );

    await SupabaseCustomerRepository(client).register(registration);

    return verify(
          () => functions.invoke(
            'register-customer',
            body: captureAny(named: 'body'),
          ),
        ).captured.single
        as Map<String, Object?>;
  }

  test('sends the CNPJ and the data of the company (RF10, RF11)', () async {
    final body = await sentBody(sampleCompanyRegistration());

    expect(body, {
      'cnpj': '12ABC34501DE35',
      'legal_name': 'Transportes Cerrado Ltda.',
      'trade_name': 'Cerrado Log',
      'registration_status': 'Ativa',
      'phone': '62999998888',
      'email': 'maria@example.com',
      'postal_code': '74000000',
      'street': 'Avenida Goiás',
      'district': 'Setor Central',
      'city': 'Goiânia',
      'state': 'GO',
      'password': '482915',
      'terms_version': '1.0',
      'marketing_consent': false,
    });
  });

  test('sends an empty trade name when the company has none', () async {
    final body = await sentBody(
      sampleCompanyRegistration(
        company: const CompanyData(
          legalName: 'Transportes Cerrado Ltda.',
          tradeName: null,
          registrationStatus: 'Ativa',
        ),
      ),
    );

    expect(body, containsPair('trade_name', null));
  });

  test('starts the session returned by the server as a customer', () async {
    respondWith(
      const FunctionResponse(
        status: 201,
        data: {'user_id': 'new-user', 'refresh_token': 'refresh'},
      ),
    );

    final session = await SupabaseCustomerRepository(client)
        .register(sampleRegistration());

    verify(() => auth.setSession('refresh')).called(1);
    expect(session.userId, 'new-user');
    expect(session.role, Role.customer);
  });

  test('reports an existing account for the CPF', () async {
    respondWith(
      const FunctionException(status: 409, details: {'reason': 'cpf_in_use'}),
    );

    await expectLater(
      SupabaseCustomerRepository(client).register(sampleRegistration()),
      throwsA(isA<AccountAlreadyExists>()),
    );
  });

  test('reports an existing account for the CNPJ', () async {
    respondWith(
      const FunctionException(status: 409, details: {'reason': 'cnpj_in_use'}),
    );

    await expectLater(
      SupabaseCustomerRepository(client).register(sampleCompanyRegistration()),
      throwsA(isA<AccountAlreadyExists>()),
    );
  });

  test('reports an e-mail already used by another account', () async {
    respondWith(
      const FunctionException(status: 409, details: {'reason': 'email_in_use'}),
    );

    await expectLater(
      SupabaseCustomerRepository(client).register(sampleRegistration()),
      throwsA(isA<EmailAlreadyInUse>()),
    );
  });

  test('passes on any other failure of the server', () async {
    respondWith(const FunctionException(status: 500));

    await expectLater(
      SupabaseCustomerRepository(client).register(sampleRegistration()),
      throwsA(isA<FunctionException>()),
    );
  });
}
