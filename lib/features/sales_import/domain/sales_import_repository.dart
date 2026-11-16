import 'package:conecta/features/sales_import/domain/sales_import.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';

abstract interface class SalesImportRepository {
  Future<SalesImport> import(SalesSheet sheet);

  Future<List<SalesImport>> recentImports();

  Future<bool> weekImported(DateTime reference);
}
