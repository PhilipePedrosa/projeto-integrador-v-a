import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/reports/domain/generate_activity_report.dart';
import 'package:conecta/features/reports/presentation/activity_report_cubit.dart';
import 'package:conecta/features/reports/presentation/activity_report_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/reports_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeReportSharer sharer;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    sharer = FakeReportSharer();

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => ActivityReportCubit(
            generateActivityReport: GenerateActivityReport(
              FakeReportsRepository(),
              FakeActivityReportRenderer(),
              sharer,
            ),
            now: () => DateTime(2026, 12, 1, 19),
          ),
          child: const ActivityReportPage(),
        ),
      ),
    );
  }

  testWidgets('generates the PDF of the period from "Gerar relatório" (T44, '
      'HU36 criterion 1)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Relatório de movimentação'), findsOneWidget);
    expect(find.text('01/12/2026'), findsNWidgets(2));

    await tester.tapButton('Gerar relatório');

    expect(sharer.files.single.name, endsWith('.pdf'));
  });

  testWidgets('generates the XLSX when the format is chosen (HU36 criterion '
      '2)', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('XLSX'));
    await tester.pumpAndSettle();
    await tester.tapButton('Gerar relatório');

    expect(sharer.files.single.name, endsWith('.xlsx'));
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
