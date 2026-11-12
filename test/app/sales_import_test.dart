import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/sales_import_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  testWidgets('an administrator imports a spreadsheet from Início and comes '
      'back to it (HU23)', (tester) async {
    final repository = FakeSalesImportRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          salesImportRepository: repository,
          salesSheetPicker: FakeSalesSheetPicker(pickedSheet),
          salesSheetReader: FakeSalesSheetReader(),
        ),
        CupertinoApp(theme: ConectaTheme.light(), home: const AdminTabBar()),
      ),
    );

    await tester.tap(find.text('Importação de vendas'));
    await tester.pumpAndSettle();
    await tester.tapButton('Escolher planilha');
    await tester.tapButton('Importar');

    expect(find.text('Importação concluída'), findsOneWidget);

    await tester.tapButton('Concluir');

    expect(repository.imported, [sampleSheet]);
    expect(find.text('Gestão'), findsOneWidget);
    expect(find.text('Importação concluída'), findsNothing);
  });
}
