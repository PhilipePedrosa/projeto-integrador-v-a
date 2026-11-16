import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/sales_import_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  testWidgets('HU27 criterion 1: with the previous week not imported, the '
      'administrator gets the notification and sees the warning in Início', (
    tester,
  ) async {
    final reminder = FakeImportReminder();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(importReminder: reminder),
        CupertinoApp(theme: ConectaTheme.light(), home: const AdminTabBar()),
      ),
    );
    await tester.pumpAndSettle();

    expect(reminder.shown, [ImportWeek.before(DateTime.now())]);
    expect(find.text('Importação pendente'), findsOneWidget);
  });

  testWidgets('HU27 criterion 2: after the import, the warning no longer '
      'appears in Início', (tester) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          salesSheetPicker: FakeSalesSheetPicker(pickedSheet),
          salesSheetReader: FakeSalesSheetReader(),
        ),
        CupertinoApp(theme: ConectaTheme.light(), home: const AdminTabBar()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapButton('Importar agora');
    await tester.tapButton('Escolher planilha');
    await tester.tapButton('Importar');
    await tester.tapButton('Concluir');

    expect(find.text('Gestão'), findsOneWidget);
    expect(find.text('Importação pendente'), findsNothing);
  });
}
