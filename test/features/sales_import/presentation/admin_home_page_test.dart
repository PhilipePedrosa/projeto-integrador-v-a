import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('opens the import of sales from the management section (T25)', (
    tester,
  ) async {
    var opened = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: ConectaTheme.light(),
        home: AdminHomePage(onOpenSalesImport: () => opened++),
      ),
    );

    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Gestão'), findsOneWidget);

    await tester.tap(find.text('Importação de vendas'));

    expect(opened, 1);
  });
}
