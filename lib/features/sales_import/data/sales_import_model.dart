import 'package:conecta/features/sales_import/domain/sales_import.dart';

class SalesImportModel {
  const SalesImportModel(this._json);

  final Map<String, Object?> _json;

  SalesImport toEntity() {
    return SalesImport(
      fileName: _json['file_name']! as String,
      periodStart: _date('period_start'),
      periodEnd: _date('period_end'),
      eligibleCount: _json['eligible_count']! as int,
      uncreditedCount: _json['uncredited_count']! as int,
      ignoredCount: _json['ignored_count']! as int,
      importedAt: _date('imported_at'),
    );
  }

  DateTime _date(String key) => DateTime.parse(_json[key]! as String);
}
