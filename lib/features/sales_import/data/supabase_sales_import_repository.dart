import 'package:conecta/features/sales_import/data/sales_import_model.dart';
import 'package:conecta/features/sales_import/domain/sale_row.dart';
import 'package:conecta/features/sales_import/domain/sales_import.dart';
import 'package:conecta/features/sales_import/domain/sales_import_errors.dart';
import 'package:conecta/features/sales_import/domain/sales_import_repository.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseSalesImportRepository implements SalesImportRepository {
  const SupabaseSalesImportRepository(this._client);

  static const _unprocessable = 422;
  static const _recentCount = 5;

  final SupabaseClient _client;

  @override
  Future<SalesImport> import(SalesSheet sheet) async {
    try {
      final response = await _client.functions.invoke(
        'import-sales',
        body: {
          'file_name': sheet.fileName,
          'rows': [for (final row in sheet.rows) _row(row)],
        },
      );

      return SalesImportModel(response.data as Map<String, Object?>).toEntity();
    } on FunctionException catch (error) {
      final details = error.details as Map<String, Object?>?;

      if (error.status == _unprocessable &&
          details?['reason'] == 'unknown_fuels') {
        throw UnknownFuels((details!['fuels']! as List<Object?>).cast());
      }

      rethrow;
    }
  }

  @override
  Future<List<SalesImport>> recentImports() async {
    final rows = await _client.rest
        .from('sales_imports')
        .select()
        .order('imported_at', ascending: false)
        .limit(_recentCount);

    return [for (final row in rows) SalesImportModel(row).toEntity()];
  }

  @override
  Future<bool> weekImported(DateTime reference) {
    return _client.rest.rpc<bool>(
      'previous_week_imported',
      params: {'p_reference': reference.toUtc().toIso8601String()},
    );
  }

  static Map<String, Object?> _row(SaleRow row) {
    return {
      'sale_number': row.saleNumber,
      'sold_at': row.soldAt.toUtc().toIso8601String(),
      'document': row.document,
      'fuel': row.fuelName,
      'liters': '${row.liters}',
      'amount': '${row.amount}',
      'unit_price': row.unitPrice?.toString(),
    };
  }
}
