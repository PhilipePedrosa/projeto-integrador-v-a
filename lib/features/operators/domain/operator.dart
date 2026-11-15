import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:flutter/foundation.dart';

@immutable
class Operator {
  const Operator({
    required this.id,
    required this.username,
    required this.name,
    required this.cpf,
    required this.role,
    required this.active,
    required this.temporaryPassword,
    required this.createdAt,
  });

  final String id;
  final String username;
  final String name;
  final Cpf cpf;
  final Role role;
  final bool active;
  final bool temporaryPassword;
  final DateTime createdAt;

  Operator copyWith({String? name, Role? role, bool? active}) {
    return Operator(
      id: id,
      username: username,
      name: name ?? this.name,
      cpf: cpf,
      role: role ?? this.role,
      active: active ?? this.active,
      temporaryPassword: temporaryPassword,
      createdAt: createdAt,
    );
  }
}
