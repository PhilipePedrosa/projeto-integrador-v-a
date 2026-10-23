import 'package:conecta/core/domain/document.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';

class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<Session> execute(Document identifier, Password password) {
    return _repository.signIn(identifier, password);
  }
}
