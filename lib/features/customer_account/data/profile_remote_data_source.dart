import 'package:conecta/core/data/remote_changes.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class ProfileRemote implements RemoteChanges {
  Future<void> updateProfile(Map<String, Object?> changes);
}

class ProfileRemoteDataSource implements ProfileRemote {
  const ProfileRemoteDataSource(this._client);

  static const _uniqueViolation = '23505';
  static const _columns = {
    'users': 'id,identifier,created_at,updated_at',
    'profiles':
        'id:user_id,person_type,name,last_name,legal_name,trade_name,'
        'registration_status,phone,email,postal_code,street,district,city,'
        'state,updated_at',
  };

  final SupabaseClient _client;

  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) {
    final query = _client.rest.from(table).select(_columns[table]!);
    final changed = since == null
        ? query
        : query.gt('updated_at', since.toUtc().toIso8601String());

    return changed
        .order('updated_at', ascending: true)
        .range(offset, offset + limit - 1);
  }

  @override
  Future<void> updateProfile(Map<String, Object?> changes) async {
    try {
      await _client.rest.rpc<void>('update_customer_profile', params: changes);
    } on PostgrestException catch (error) {
      throw error.code == _uniqueViolation ? const EmailAlreadyInUse() : error;
    }
  }
}
