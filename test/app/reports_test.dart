import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/reports_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  testWidgets('HU35 criterion 1: the administrator sees how many redemptions '
      'each operator made in the period', (tester) async {
    final reports = FakeReportsRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(reportsRepository: reports),
        CupertinoApp(theme: ConectaTheme.light(), home: const AdminTabBar()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resgates por operador'));
    await tester.pumpAndSettle();

    expect(reports.periods, hasLength(1));
    expect(find.text('João Pereira'), findsOneWidget);
    expect(find.text('12 resgates'), findsOneWidget);
  });

  testWidgets('HU36 criterion 1: the administrator generates the PDF of the '
      'movement and the share sheet opens with it', (tester) async {
    final sharer = FakeReportSharer();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(reportSharer: sharer),
        CupertinoApp(theme: ConectaTheme.light(), home: const AdminTabBar()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Relatório de movimentação'));
    await tester.pumpAndSettle();
    await tester.tapButton('Gerar relatório');

    expect(sharer.files.single.mimeType, 'application/pdf');
    expect(sharer.files.single.bytes.take(4), [37, 80, 68, 70]);
  });
}
