import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/sales_import/domain/check_weekly_import.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_cubit.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sales_import_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  final monday = DateTime.utc(2026, 10, 12, 12);
  late int opened;
  late int reports;
  late int activity;
  late int redemptions;

  Future<void> pumpPage(
    WidgetTester tester, {
    bool imported = false,
    CupertinoThemeData? theme,
  }) async {
    opened = 0;
    reports = 0;
    activity = 0;
    redemptions = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => AdminHomeCubit(
            checkWeeklyImport: CheckWeeklyImport(
              FakeSalesImportRepository(
                importedWeeks: {if (imported) ImportWeek.before(monday)},
              ),
              FakeImportReminder(),
            ),
            now: () => monday,
          )..load(),
          child: AdminHomePage(
            onOpenSalesImport: () => opened++,
            onOpenRedemptionsByOperator: () => reports++,
            onOpenActivityReport: () => activity++,
            onRedeem: () => redemptions++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens the import of sales from the management section (T25)', (
    tester,
  ) async {
    await pumpPage(tester, imported: true);

    expect(
      find.descendant(
        of: find.byType(ConectaLargeTitle),
        matching: find.text('Início'),
      ),
      findsOneWidget,
    );
    expect(find.text('Gestão'), findsOneWidget);

    await tester.tap(find.text('Importação de vendas'));

    expect(opened, 1);
  });

  testWidgets('opens the redemptions by operator from the management '
      'section (T25, HU35)', (tester) async {
    await pumpPage(tester, imported: true);

    await tester.tap(find.text('Resgates por operador'));

    expect(reports, 1);
  });

  testWidgets('opens the movement report from the management section (T25, '
      'HU36)', (tester) async {
    await pumpPage(tester, imported: true);

    await tester.tap(find.text('Relatório de movimentação'));

    expect(activity, 1);
  });

  testWidgets('starts the redemption from "Resgatar pontos" (T25)', (
    tester,
  ) async {
    await pumpPage(tester, imported: true);

    await tester.tapButton('Resgatar pontos');

    expect(redemptions, 1);
  });

  testWidgets('warns about the week without sales imported (T25, HU27 '
      'criterion 1)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Importação pendente'), findsOneWidget);
    expect(
      find.text('Não há vendas importadas da semana de 05/10 a 11/10.'),
      findsOneWidget,
    );

    await tester.tapButton('Importar agora');

    expect(opened, 1);
  });

  testWidgets('shows no warning when the week was imported (HU27 criterion '
      '2)', (tester) async {
    await pumpPage(tester, imported: true);

    expect(find.text('Importação pendente'), findsNothing);
    expect(find.text('Importar agora'), findsNothing);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page with the warning meets the '
        'contrast and tap target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
