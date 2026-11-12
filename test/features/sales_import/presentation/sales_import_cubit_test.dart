import 'package:conecta/features/sales_import/domain/import_sales.dart';
import 'package:conecta/features/sales_import/domain/sales_import_errors.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sales_import_fakes.dart';

void main() {
  late FakeSalesImportRepository repository;

  SalesImportCubit cubit({
    Exception? failure,
    UnreadableSheet? unreadable,
    bool picks = true,
  }) {
    repository = FakeSalesImportRepository(failure: failure);

    return SalesImportCubit(
      importSales: ImportSales(repository),
      picker: FakeSalesSheetPicker(picks ? pickedSheet : null),
      reader: FakeSalesSheetReader(failure: unreadable),
    );
  }

  test('lists the last imports (T42)', () async {
    final salesImport = cubit();

    await salesImport.load();

    expect(salesImport.state.recentImports, sampleRecentImports);
  });

  test('reads the chosen spreadsheet and shows its period', () async {
    final salesImport = cubit();

    await salesImport.pickFile();

    expect(salesImport.state.sheet, sampleSheet);
    expect(salesImport.state.errorMessage, isNull);
  });

  test(
    'keeps the state when the administrator gives up of the choice',
    () async {
      final salesImport = cubit(picks: false);

      await salesImport.pickFile();

      expect(salesImport.state.sheet, isNull);
    },
  );

  test('tells why the spreadsheet cannot be read', () async {
    final salesImport = cubit(
      unreadable: const UnreadableSheet('A planilha não tem nenhuma venda.'),
    );

    await salesImport.pickFile();

    expect(salesImport.state.sheet, isNull);
    expect(salesImport.state.errorMessage, 'A planilha não tem nenhuma venda.');
  });

  test('imports the spreadsheet and keeps the summary (criterion 1)', () async {
    final salesImport = cubit();

    await salesImport.pickFile();
    final importing = salesImport.import();

    expect(salesImport.state.isBusy, isTrue);

    await importing;

    expect(repository.imported, [sampleSheet]);
    expect(salesImport.state.result, sampleImport);
    expect(salesImport.state.isBusy, isFalse);
  });

  test('does not import before a spreadsheet is chosen', () async {
    final salesImport = cubit();

    await salesImport.import();

    expect(repository.imported, isEmpty);
  });

  test('lists the fuels that must be registered first', () async {
    final salesImport = cubit(
      failure: const UnknownFuels(['Diesel S10', 'GNV']),
    );

    await salesImport.pickFile();
    await salesImport.import();

    expect(
      salesImport.state.errorMessage,
      'Cadastre antes os combustíveis Diesel S10, GNV.',
    );
    expect(salesImport.state.result, isNull);
  });

  test('tells that the import failed', () async {
    final salesImport = cubit(failure: Exception('offline'));

    await salesImport.pickFile();
    await salesImport.import();

    expect(
      salesImport.state.errorMessage,
      'Não foi possível importar a planilha. Tente de novo.',
    );
    expect(salesImport.state.isBusy, isFalse);
  });
}
