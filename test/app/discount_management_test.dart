import 'package:conecta/app/admin_tab_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/catalog_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  final gasoline = fuel('Gasolina comum', '6.49');
  late FakeCatalogRepository catalog;

  Future<void> openStore(WidgetTester tester) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(catalogRepository: catalog),
        const CupertinoApp(home: AdminTabBar()),
      ),
    );
    await tester.tap(find.text('Loja').last);
    await tester.pumpAndSettle();
  }

  testWidgets('HU19 criterion 1: the discount of R\$ 20 every 200 L of regular '
      'gasoline, valid for 30 days, appears in the Loja with these data', (
    tester,
  ) async {
    catalog = FakeCatalogRepository([gasoline]);
    await openStore(tester);

    await tester.tap(find.text('Adicionar desconto'));
    await tester.pumpAndSettle();
    await tester.fill('Valor', '20');
    await tester.tap(find.text('Combustível'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gasolina comum').last);
    await tester.pumpAndSettle();
    await tester.fill('Litragem do marco', '200');
    await tester.fill('Validade em dias', '30');
    await tester.tapButton('Salvar');

    expect(find.text(r'R$ 20,00 a cada 200,00 L'), findsOneWidget);
    expect(
      find.text('Gasolina comum, validade de 30 dias, acumula'),
      findsOneWidget,
    );
  });

  testWidgets('HU19 criterion 2: the change of a type of discount goes to the '
      'server, which keeps the earned discounts as they were', (tester) async {
    catalog = FakeCatalogRepository([gasoline], [], [discountType(gasoline)]);
    await openStore(tester);

    await tester.tap(find.text(r'R$ 20,00 a cada 200,00 L'));
    await tester.pumpAndSettle();
    await tester.fill('Valor', '25');
    await tester.tapButton('Salvar');

    expect(catalog.savedDiscountTypes.single.id, 'id-Gasolina comum-200');
    expect(find.text(r'R$ 25,00 a cada 200,00 L'), findsOneWidget);
  });
}
