import 'package:conecta/features/sales_import/domain/sales_import.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';
import 'package:flutter/foundation.dart';

@immutable
class SalesImportState {
  const SalesImportState({
    this.recentImports = const [],
    this.sheet,
    this.isBusy = false,
    this.errorMessage,
    this.result,
  });

  final List<SalesImport> recentImports;
  final SalesSheet? sheet;
  final bool isBusy;
  final String? errorMessage;
  final SalesImport? result;

  SalesImportState copyWith({
    List<SalesImport>? recentImports,
    SalesSheet? sheet,
    bool? isBusy,
    String? errorMessage,
    SalesImport? result,
  }) {
    return SalesImportState(
      recentImports: recentImports ?? this.recentImports,
      sheet: sheet ?? this.sheet,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage,
      result: result ?? this.result,
    );
  }
}
