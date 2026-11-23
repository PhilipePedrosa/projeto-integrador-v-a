import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/domain/operator_repository.dart';

class ManageOperators {
  const ManageOperators(this._repository);

  final OperatorRepository _repository;

  Future<List<Operator>> list({required bool active}) {
    return _repository.list(active: active);
  }

  Future<Operator> update(
    Operator operator, {
    required String name,
    required Role role,
  }) async {
    final trimmed = name.trim();

    await _repository.update(operator.id, name: trimmed, role: role);

    return operator.copyWith(name: trimmed, role: role);
  }

  Future<Operator> setActive(Operator operator, {required bool active}) async {
    await _repository.setActive(operator.id, active: active);

    return operator.copyWith(active: active);
  }

  Future<String> resetPassword(Operator operator) {
    return _repository.resetPassword(operator.id);
  }
}
