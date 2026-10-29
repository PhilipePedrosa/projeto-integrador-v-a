import 'package:conecta/core/data/remote_changes.dart';
import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CatalogRemoteDataSource implements RemoteChanges {
  const CatalogRemoteDataSource(this._client);

  static const _uniqueViolation = '23505';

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

  Future<void> saveFuel(FuelDraft draft) async {
    try {
      await _client.rest.rpc<void>(
        'save_fuel',
        params: {
          'p_id': draft.id,
          'p_name': draft.name,
          'p_price_per_liter': '${draft.pricePerLiter}',
          'p_points_per_liter': '${draft.pointsPerLiter}',
        },
      );
    } on PostgrestException catch (error) {
      throw error.code == _uniqueViolation ? const DuplicatedFuelName() : error;
    }
  }

  Future<void> deleteFuel(String id) {
    return _client.rest
        .from('fuels')
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id);
  }
}
