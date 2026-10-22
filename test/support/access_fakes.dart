import 'package:conecta/core/domain/document.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.failure});

  final Exception? failure;
  final attempts = <(String, String)>[];

  @override
  Future<Session> signIn(Document identifier, Password password) async {
    attempts.add((identifier.value, password.value));

    if (failure case final failure?) {
      throw failure;
    }

    return const Session(userId: 'customer-1', role: Role.customer);
  }
}
