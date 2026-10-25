import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/data/supabase_operator_repository.dart';
import 'package:conecta/features/operators/domain/new_operator.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

void main() {
  late MockSupabaseClient client;
  late MockFunctionsClient functions;
  final operator = NewOperator(
    username: 'ana',
    name: 'Ana Lima',
    cpf: Cpf('529.982.247-25'),
    role: Role.admin,
  );

  setUp(() {
    client = MockSupabaseClient();
    functions = MockFunctionsClient();
    when(() => client.functions).thenReturn(functions);
  });

  void respondWith(Object outcome) {
    final call = when(
      () =>
          functions.invoke('manage-operator/create', body: any(named: 'body')),
    );

    if (outcome is FunctionException) {
      call.thenThrow(outcome);
    } else {
      call.thenAnswer((_) async => outcome as FunctionResponse);
    }
  }

  test('creates the operator in manage-operator and gives the temporary '
      'password', () async {
    respondWith(
      FunctionResponse(status: 201, data: {'temporary_password': '123123'}),
    );

    final password = await SupabaseOperatorRepository(client).create(operator);

    verify(
      () => functions.invoke(
        'manage-operator/create',
        body: {
          'username': 'ana',
          'name': 'Ana Lima',
          'cpf': '52998224725',
          'role': 2,
        },
      ),
    ).called(1);
    expect(password, '123123');
  });

  test('points the field another operator already has (RN05)', () async {
    for (final (field, expected) in [
      ('username', OperatorField.username),
      ('cpf', OperatorField.cpf),
    ]) {
      respondWith(
        FunctionException(
          status: 409,
          details: {'reason': 'duplicated_field', 'field': field},
        ),
      );

      await expectLater(
        SupabaseOperatorRepository(client).create(operator),
        throwsA(
          isA<DuplicatedOperatorField>().having(
            (error) => error.field,
            'field',
            expected,
          ),
        ),
      );
    }
  });

  test('passes on the other failures', () async {
    respondWith(const FunctionException(status: 403));

    await expectLater(
      SupabaseOperatorRepository(client).create(operator),
      throwsA(isA<FunctionException>()),
    );
  });
}
