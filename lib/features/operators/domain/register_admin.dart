import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/new_operator.dart';
import 'package:conecta/features/operators/domain/operator_repository.dart';

class RegisterAdmin {
  const RegisterAdmin(this._repository);

  final OperatorRepository _repository;

  Future<String> execute({
    required String username,
    required String name,
    required Cpf cpf,
  }) {
    return _repository.create(
      NewOperator(username: username, name: name, cpf: cpf, role: Role.admin),
    );
  }
}
