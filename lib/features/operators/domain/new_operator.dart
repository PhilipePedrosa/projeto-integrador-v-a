import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';

class NewOperator {
  const NewOperator({
    required this.username,
    required this.name,
    required this.cpf,
    required this.role,
  });

  final String username;
  final String name;
  final Cpf cpf;
  final Role role;
}
