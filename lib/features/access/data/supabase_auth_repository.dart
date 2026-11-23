import 'dart:convert';

import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/domain/sign_in_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  static const _unauthorized = 401;
  static const _forbidden = 403;
  static const _locked = 423;

  final SupabaseClient _client;

  @override
  Future<SignInOutcome> signIn(
    String identifier,
    String password, {
    NetworkProof? proof,
    String? deviceCredential,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'authenticate',
        body: {
          'identifier': identifier,
          'password': password,
          if (proof != null)
            'proof': {'nonce': proof.nonce, 'signature': proof.signature},
          'credential': ?deviceCredential,
        },
      );
      final data = response.data as Map<String, Object?>;

      await _client.auth.setSession(data['refresh_token']! as String);

      return SignInOutcome(
        session: Session(
          userId: data['user_id']! as String,
          role: _role(data['role']! as int),
          temporaryPassword: data['temporary_password'] == true,
        ),
        deviceCredential: data['credential'] as String?,
      );
    } on FunctionException catch (error) {
      throw switch (error.status) {
        _unauthorized => const InvalidCredentials(),
        _forbidden => _refusal(error),
        _locked => SignInLocked(_lockEnd(error)),
        _ => error,
      };
    }
  }

  @override
  Future<Session?> currentSession() async {
    return _session(_client.auth.currentSession);
  }

  @override
  Future<Session> changePassword(Password newPassword) async {
    await _client.functions.invoke(
      'change-password',
      body: {'new_password': newPassword.value},
    );

    final renewed = await _client.auth.refreshSession();

    return _session(renewed.session) ??
        (throw StateError('The renewed session has no role.'));
  }

  @override
  Future<void> signOut() async {
    final userId = _client.auth.currentUser?.id;

    if (userId != null) {
      await _client.rest.from('trusted_devices').delete().eq('user_id', userId);
    }

    await _client.auth.signOut();
  }

  @override
  Future<Session> enterHotPetroMode(NetworkProof proof) async {
    try {
      final response = await _client.functions.invoke(
        'enter-hot-petro-mode',
        body: {
          'proof': {'nonce': proof.nonce, 'signature': proof.signature},
        },
      );
      final data = response.data as Map<String, Object?>;

      await _client.auth.setSession(data['refresh_token']! as String);

      return Session(userId: data['user_id']! as String, role: Role.station);
    } on FunctionException catch (error) {
      throw error.status == _forbidden ? const OutsideStationNetwork() : error;
    }
  }

  static Session? _session(supabase.Session? current) {
    if (current == null) {
      return null;
    }

    final claims = _claims(current.accessToken);
    final code = claims['user_role'];

    return code is int
        ? Session(
            userId: current.user.id,
            role: _role(code),
            temporaryPassword: claims['temporary_password'] == true,
          )
        : null;
  }

  static Role _role(int code) => Role.values[code - 1];

  static Exception _refusal(FunctionException error) {
    final details = error.details as Map<String, Object?>?;

    return details?['reason'] == 'outside_station_network'
        ? const OutsideStationNetwork()
        : const InvalidCredentials();
  }

  static DateTime _lockEnd(FunctionException error) {
    final details = error.details as Map<String, Object?>;

    return DateTime.parse(details['locked_until']! as String);
  }

  static Map<String, Object?> _claims(String accessToken) {
    final payload = accessToken.split('.')[1];

    return jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(payload))),
    ) as Map<String, Object?>;
  }
}
