import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/sales_import/domain/import_sales.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_cubit.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_page.dart';
import 'package:conecta/features/sales_import/presentation/sales_import_summary_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sales_import_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  final now = DateTime(2026, 10, 14, 8);
  late FakeSalesImportRepository repository;
  late int finished;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    repository = FakeSalesImportRepository();
    finished = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => SalesImportCubit(
            importSales: ImportSales(repository),
            picker: FakeSalesSheetPicker(pickedSheet),
            reader: FakeSalesSheetReader(),
          )..load(),
          child: SalesImportPage(now: () => now, onFinished: () => finished++),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool isEnabled(WidgetTester tester, String label) {
    return tester
        .widget<CupertinoButton>(find.widgetWithText(CupertinoButton, label))
        .enabled;
  }

  testWidgets('lists the last imports and waits for a spreadsheet (T42)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Importação'), findsOneWidget);
    expect(find.text('Últimas importações'), findsOneWidget);
    expect(find.text('21/09 a 27/09'), findsOneWidget);
    expect(find.text('Importada em 28/09/2026, às 8h40'), findsOneWidget);
    expect(find.text('Importada em 21/09/2026, às 9h'), findsOneWidget);
    expect(isEnabled(tester, 'Importar'), isFalse);
  });

  testWidgets('shows the file, the lines and the period of the spreadsheet', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tapButton('Escolher planilha');

    expect(find.text('vendas-outubro.xlsx'), findsOneWidget);
    expect(find.text('3 linhas'), findsOneWidget);
    expect(find.text('28/09 a 11/10'), findsOneWidget);
    expect(find.text('Trocar'), findsOneWidget);
    expect(isEnabled(tester, 'Importar'), isTrue);
  });

  testWidgets('shows the summary of the import with the next distribution '
      '(criterion 1, T43)', (tester) async {
    await pumpPage(tester);

    await tester.tapButton('Escolher planilha');
    await tester.tapButton('Importar');

    expect(find.byType(SalesImportSummaryPage), findsOneWidget);
    expect(find.text('Importação concluída'), findsOneWidget);
    expect(find.text('Vendas de 28/09 a 11/10'), findsOneWidget);
    expect(find.text('3 linhas lidas da planilha'), findsOneWidget);
    expect(find.text('Registrados para a próxima distribuição'), findsOne);
    expect(find.text('312'), findsOneWidget);
    expect(find.text('Registrados sem crédito'), findsOneWidget);
    expect(find.text('401'), findsOneWidget);
    expect(find.text('Ignorados'), findsOneWidget);
    expect(find.text('571'), findsOneWidget);
    expect(
      find.text(
        'Os pontos, a litragem e os descontos conquistados serão '
        'creditados na segunda-feira, 19/10, às 9h.',
      ),
      findsOneWidget,
    );

    await tester.tapButton('Concluir');

    expect(finished, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the import and its summary meet the '
        'contrast and tap target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(tester, theme: theme);
      await tester.tapButton('Escolher planilha');

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

      await tester.tapButton('Importar');

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
