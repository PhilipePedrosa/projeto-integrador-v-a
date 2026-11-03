import 'package:conecta/core/domain/role.dart';

class Session {
  const Session({
    required this.userId,
    required this.role,
    this.temporaryPassword = false,
  });

  final String userId;
  final Role role;
  final bool temporaryPassword;
}
