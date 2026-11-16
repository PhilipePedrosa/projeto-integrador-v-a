import 'dart:typed_data';

import 'package:conecta/features/sales_import/domain/import_reminder.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:conecta/features/sales_import/domain/picked_sheet.dart';
import 'package:conecta/features/sales_import/domain/sale_row.dart';
import 'package:conecta/features/sales_import/domain/sales_import.dart';
import 'package:conecta/features/sales_import/domain/sales_import_errors.dart';
import 'package:conecta/features/sales_import/domain/sales_import_repository.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_picker.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_reader.dart';
import 'package:decimal/decimal.dart';

final pickedSheet = PickedSheet(
  name: 'vendas-outubro.xlsx',
  bytes: Uint8List.fromList([1]),
);

final sampleSheet = SalesSheet(
  fileName: 'vendas-outubro.xlsx',
  rows: [
    for (final (index, day) in [28, 6, 11].indexed)
      SaleRow(
        saleNumber: '${1001 + index}',
        soldAt: DateTime(2026, day == 28 ? 9 : 10, day, 12),
        document: '52998224725',
        fuelName: 'Gasolina comum',
        liters: Decimal.parse('38.20'),
        amount: Decimal.parse('240.28'),
        unitPrice: null,
      ),
  ],
);

SalesImport salesImport({
  required DateTime start,
  required DateTime end,
  required DateTime importedAt,
}) {
  return SalesImport(
    fileName: 'vendas.xlsx',
    periodStart: start,
    periodEnd: end,
    eligibleCount: 312,
    uncreditedCount: 401,
    ignoredCount: 571,
    importedAt: importedAt,
  );
}

final sampleImport = salesImport(
  start: DateTime(2026, 9, 28, 12),
  end: DateTime(2026, 10, 11, 12),
  importedAt: DateTime(2026, 10, 14, 8, 40),
);

final sampleRecentImports = [
  salesImport(
    start: DateTime(2026, 9, 21),
    end: DateTime(2026, 9, 27, 22),
    importedAt: DateTime(2026, 9, 28, 8, 40),
  ),
  salesImport(
    start: DateTime(2026, 9, 14),
    end: DateTime(2026, 9, 20, 22),
    importedAt: DateTime(2026, 9, 21, 9),
  ),
];

class FakeSalesSheetPicker implements SalesSheetPicker {
  FakeSalesSheetPicker([this.file]);

  final PickedSheet? file;

  @override
  Future<PickedSheet?> pick() async => file;
}

class FakeSalesSheetReader implements SalesSheetReader {
  FakeSalesSheetReader({this.failure});

  final UnreadableSheet? failure;

  @override
  SalesSheet read(PickedSheet file) {
    if (failure case final failure?) {
      throw failure;
    }

    return sampleSheet;
  }
}

class FakeSalesImportRepository implements SalesImportRepository {
  FakeSalesImportRepository({
    this.failure,
    this.checkFailure,
    List<SalesImport>? recent,
    Set<ImportWeek>? importedWeeks,
  }) : recent = recent ?? sampleRecentImports,
       importedWeeks = importedWeeks ?? {};

  Exception? failure;
  Exception? checkFailure;
  final List<SalesImport> recent;
  final Set<ImportWeek> importedWeeks;
  final imported = <SalesSheet>[];

  @override
  Future<SalesImport> import(SalesSheet sheet) async {
    imported.add(sheet);

    if (failure case final failure?) {
      throw failure;
    }

    importedWeeks.add(ImportWeek.before(DateTime.now()));

    return sampleImport;
  }

  @override
  Future<bool> weekImported(DateTime reference) async {
    if (checkFailure case final failure?) {
      throw failure;
    }

    return importedWeeks.contains(ImportWeek.before(reference));
  }

  @override
  Future<List<SalesImport>> recentImports() async => recent;
}

class FakeImportReminder implements ImportReminder {
  final shown = <ImportWeek>[];
  final scheduled = <(ImportWeek, DateTime)>[];
  var cancellations = 0;

  @override
  Future<void> show(ImportWeek week) async => shown.add(week);

  @override
  Future<void> schedule(ImportWeek week, DateTime at) async {
    scheduled.add((week, at));
  }

  @override
  Future<void> cancelScheduled() async => cancellations++;
}
