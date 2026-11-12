import 'package:conecta/features/sales_import/domain/sales_import.dart';
import 'package:conecta/features/sales_import/domain/sales_import_repository.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';

class ImportSales {
  const ImportSales(this._repository);

  final SalesImportRepository _repository;

  Future<SalesImport> execute(SalesSheet sheet) => _repository.import(sheet);

  Future<List<SalesImport>> recentImports() => _repository.recentImports();
}
