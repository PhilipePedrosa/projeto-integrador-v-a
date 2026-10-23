import 'package:conecta/core/domain/document.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  static const _unauthorized = 401;
  static const _locked = 423;

  final SupabaseClient _client;

  @override
  Future<Session> signIn(Document identifier, Password password) async {
    try {
      final response = await _client.functions.invoke(
        'authenticate',
        body: {'identifier': identifier.value, 'password': password.value},
      );
      final data = response.data as Map<String, Object?>;

      await _client.auth.setSession(data['refresh_token']! as String);

      return Session(
        userId: data['user_id']! as String,
        role: Role.values[(data['role']! as int) - 1],
      );
    } on FunctionException catch (error) {
      throw switch (error.status) {
        _unauthorized => const InvalidCredentials(),
        _locked => SignInLocked(_lockEnd(error)),
        _ => error,
      };
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  static DateTime _lockEnd(FunctionException error) {
    final details = error.details as Map<String, Object?>;

    return DateTime.parse(details['locked_until']! as String);
  }
}
