import 'package:conecta/core/domain/document.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/session.dart';

abstract interface class AuthRepository {
  Future<Session> signIn(Document identifier, Password password);

  Future<void> signOut();
}
