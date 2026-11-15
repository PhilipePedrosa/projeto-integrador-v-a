import 'package:conecta/core/domain/role.dart';

String roleLabel(Role role) {
  return role == Role.admin ? 'Administrador' : 'Frentista';
}
