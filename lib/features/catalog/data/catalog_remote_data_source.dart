import 'package:conecta/core/data/remote_changes.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CatalogRemoteDataSource implements RemoteChanges {
  const CatalogRemoteDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Map<String, Object?>>> changedSince(
    String table,
    DateTime? since, {
    required int offset,
    required int limit,
  }) {
    final query = _client.rest.from(table).select();
    final changed = since == null
        ? query
        : query.gt('updated_at', since.toUtc().toIso8601String());

    return changed
        .order('updated_at', ascending: true)
        .order('id', ascending: true)
        .range(offset, offset + limit - 1);
  }
}
