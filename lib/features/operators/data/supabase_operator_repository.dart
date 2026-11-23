import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/data/operator_model.dart';
import 'package:conecta/features/operators/domain/new_operator.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/domain/operator_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseOperatorRepository implements OperatorRepository {
  const SupabaseOperatorRepository(this._client);

  static const _conflict = 409;
  static const _ownAccess = '22023';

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
          'role': _roleValue(operator.role),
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

  @override
  Future<List<Operator>> list({required bool active}) async {
    final rows = await _client.rest.rpc<List<dynamic>>(
      'list_operators',
      params: {'p_active': active},
    );

    return [
      for (final row in rows.cast<Map<String, Object?>>())
        OperatorModel(row).toEntity(),
    ];
  }

  @override
  Future<void> update(String id, {required String name, required Role role}) {
    return _change('update_operator', {
      'p_id': id,
      'p_name': name,
      'p_role': _roleValue(role),
    });
  }

  @override
  Future<void> setActive(String id, {required bool active}) {
    return _change('set_operator_active', {'p_id': id, 'p_active': active});
  }

  @override
  Future<String> resetPassword(String id) {
    return _change('reset_operator_password', {'p_id': id});
  }

  Future<T> _change<T>(String function, Map<String, Object> params) async {
    try {
      return await _client.rest.rpc<T>(function, params: params);
    } on PostgrestException catch (error) {
      if (error.code == _ownAccess) {
        throw const OwnAccessUnchangeable();
      }

      rethrow;
    }
  }

  static int _roleValue(Role role) => role.index + 1;
}
