import 'package:conecta/app/admin_tab_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/catalog_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeCatalogRepository catalog;

  Future<void> openTotem(WidgetTester tester) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(catalogRepository: catalog),
        const CupertinoApp(home: AdminTabBar()),
      ),
    );
    await tester.tap(find.text('Totem').last);
    await tester.pumpAndSettle();
  }

  testWidgets('HU17 criterion 1: the registered fuel appears in the Totem with '
      'the price and the points per liter', (tester) async {
    catalog = FakeCatalogRepository();
    await openTotem(tester);

    await tester.tap(find.bySemanticsLabel('Adicionar combustível'));
    await tester.pumpAndSettle();
    await tester.fill('Nome', 'Gasolina comum');
    await tester.fill('Preço por litro', '6,49');
    await tester.fill('Pontos por litro', '1');
    await tester.tapButton('Salvar');

    expect(find.text('Gasolina comum'), findsOneWidget);
    expect(find.text(r'R$ 6,49'), findsOneWidget);
    expect(find.text('1,00 pontos por litro'), findsOneWidget);
  });

  testWidgets('HU17 criterion 2: the change of the points per liter goes to '
      'the server, which starts a new points rule', (tester) async {
    catalog = FakeCatalogRepository([fuel('Etanol', '4.59')]);
    await openTotem(tester);

    await tester.tap(find.text('Etanol'));
    await tester.pumpAndSettle();
    await tester.fill('Pontos por litro', '2');
    await tester.tapButton('Salvar');

    expect(catalog.savedFuels.single.id, 'id-Etanol');
    expect(catalog.savedFuels.single.pointsPerLiter.toString(), '2');
    expect(find.text('2,00 pontos por litro'), findsOneWidget);
  });

  testWidgets('HU17 criterion 3: when the administrator does not confirm the '
      'deletion, nothing is deleted', (tester) async {
    catalog = FakeCatalogRepository([fuel('Etanol', '4.59')]);
    await openTotem(tester);

    await tester.tap(find.text('Etanol'));
    await tester.pumpAndSettle();
    await tester.tapButton('Excluir combustível');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(catalog.deletedFuels, isEmpty);
    expect(find.text('Excluir combustível'), findsOneWidget);
  });
}
