import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';

class RepeatedTemporaryPassword implements Exception {
  const RepeatedTemporaryPassword();
}

class ChangeTemporaryPassword {
  const ChangeTemporaryPassword(this._repository);

  final AuthRepository _repository;

  Future<Session> execute(Password newPassword) async {
    if (newPassword.isTemporary()) {
      throw const RepeatedTemporaryPassword();
    }

    return _repository.changePassword(newPassword);
  }
}
