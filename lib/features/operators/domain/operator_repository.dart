import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/new_operator.dart';
import 'package:conecta/features/operators/domain/operator.dart';

abstract interface class OperatorRepository {
  Future<String> create(NewOperator operator);

  Future<List<Operator>> list({required bool active});

  Future<void> update(String id, {required String name, required Role role});

  Future<void> setActive(String id, {required bool active});

  Future<String> resetPassword(String id);
}
