import 'package:conecta/features/operators/domain/new_operator.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/domain/operator_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseOperatorRepository implements OperatorRepository {
  const SupabaseOperatorRepository(this._client);

  static const _conflict = 409;

  final SupabaseClient _client;

  @override
  Future<String> create(NewOperator operator) async {
    try {
      final response = await _client.functions.invoke(
        'manage-operator/create',
        body: {
          'username': operator.username,
          'name': operator.name,
          'cpf': operator.cpf.value,
          'role': operator.role.index + 1,
        },
      );
      final data = response.data as Map<String, Object?>;

      return data['temporary_password']! as String;
    } on FunctionException catch (error) {
      if (error.status != _conflict) {
        rethrow;
      }

      final details = error.details as Map<String, Object?>;

      throw DuplicatedOperatorField(
        OperatorField.values.byName(details['field']! as String),
      );
    }
  }
}
