import 'dart:math';

import 'package:conecta/core/data/remote_changes.dart';
import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CatalogRemoteDataSource implements RemoteChanges {
  const CatalogRemoteDataSource(this._client);

  static const _uniqueViolation = '23505';
  static const _imagesBucket = 'products';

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

  Future<void> deleteFuel(String id) => _markDeleted('fuels', id);

  Future<String> uploadImage(PickedImage image) async {
    final path = '${_randomName()}.${image.extension}';

    await _client.storage
        .from(_imagesBucket)
        .uploadBinary(
          path,
          image.bytes,
          fileOptions: FileOptions(contentType: 'image/${image.extension}'),
        );

    return path;
  }

  String imageUrl(String path) {
    return _client.storage.from(_imagesBucket).getPublicUrl(path);
  }

  Future<void> saveProduct(ProductDraft draft, {String? imagePath}) {
    final data = {
      'name': draft.name,
      'price': '${draft.price}',
      'points_cost': '${draft.pointsCost}',
      'image_path': ?imagePath,
    };
    final products = _client.rest.from('products');

    return draft.id == null
        ? products.insert(data)
        : products.update(data).eq('id', draft.id!);
  }

  Future<void> deleteProduct(String id) => _markDeleted('products', id);

  Future<void> saveDiscountType(DiscountTypeDraft draft) {
    final data = {
      'fuel_id': draft.fuelId,
      'amount': '${draft.amount}',
      'milestone_liters': '${draft.milestoneLiters}',
      'validity_days': draft.validityDays,
      'non_cumulative': draft.nonCumulative,
    };
    final types = _client.rest.from('discount_types');

    return draft.id == null
        ? types.insert(data)
        : types.update(data).eq('id', draft.id!);
  }

  Future<void> deleteDiscountType(String id) {
    return _markDeleted('discount_types', id);
  }

  Future<void> _markDeleted(String table, String id) {
    return _client.rest
        .from(table)
        .update({'deleted_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id);
  }

  static String _randomName() {
    final random = Random.secure();

    return [
      for (var index = 0; index < 16; index++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}
