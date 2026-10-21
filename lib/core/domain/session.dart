import 'package:conecta/core/domain/role.dart';

class Session {
  const Session({required this.userId, required this.role});

  final String userId;
  final Role role;
}
