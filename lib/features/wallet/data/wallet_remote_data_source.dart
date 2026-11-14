import 'package:conecta/core/data/remote_changes.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WalletRemoteDataSource implements RemoteChanges {
  const WalletRemoteDataSource(this._client);

  static const _columns = {
    'wallets': 'id:user_id,points,updated_at',
    'wallet_fuel_volumes': 'id:fuel_id,liters,updated_at',
    'refuelings':
        'id:sale_number,sold_at,fuel_id,liters,amount,unit_price,points,'
        'credited_at,updated_at',
  };
  static const _keys = {
    'wallets': 'user_id',
    'wallet_fuel_volumes': 'fuel_id',
    'refuelings': 'sale_number',
  };

  final SupabaseClient _client;

  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) {
    final query = _client.rest.from(table).select(_columns[table] ?? '*');
    final changed = since == null
        ? query
        : query.gt('updated_at', since.toUtc().toIso8601String());

    return changed
        .order('updated_at', ascending: true)
        .order(_keys[table] ?? 'id', ascending: true)
        .range(offset, offset + limit - 1);
  }
}
