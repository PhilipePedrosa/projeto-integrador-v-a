import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/operator.dart';

class OperatorModel {
  const OperatorModel(this._json);

  final Map<String, Object?> _json;

  Operator toEntity() {
    return Operator(
      id: _json['id']! as String,
      username: _json['username']! as String,
      name: _json['name']! as String,
      cpf: Cpf(_json['cpf']! as String),
      role: Role.values[(_json['role']! as int) - 1],
      active: _json['active']! as bool,
      temporaryPassword: _json['temporary_password']! as bool,
      createdAt: DateTime.parse(_json['created_at']! as String),
    );
  }
}
