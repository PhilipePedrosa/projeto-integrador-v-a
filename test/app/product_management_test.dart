import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/catalog_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeCatalogRepository catalog;

  Future<void> openStore(WidgetTester tester, Widget tabBar) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          catalogRepository: catalog,
          productImagePicker: FakeProductImagePicker(pickedImage),
        ),
        CupertinoApp(home: tabBar),
      ),
    );
    await tester.tap(find.text('Loja').last);
    await tester.pumpAndSettle();
  }

  testWidgets('HU18 criterion 1: the product registered with an image appears '
      'in the store of the customer with the image and the points cost', (
    tester,
  ) async {
    catalog = FakeCatalogRepository();
    await openStore(tester, const AdminTabBar());

    await tester.tap(find.text('Adicionar produto'));
    await tester.pumpAndSettle();
    await tester.tapButton('Escolher imagem');
    await tester.fill('Nome', 'Boné');
    await tester.fill('Preço', '30');
    await tester.fill('Custo em pontos', '250');
    await tester.tapButton('Salvar');

    expect(catalog.savedProducts.single.$2, same(pickedImage));

    await openStore(tester, const CustomerTabBar());

    expect(find.text('Boné'), findsOneWidget);
    expect(find.text('250,00 pontos'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('HU18 criterion 2: the product deleted with the confirmation '
      'leaves the store', (tester) async {
    catalog = FakeCatalogRepository([], [product('Boné', '250')]);
    await openStore(tester, const AdminTabBar());

    await tester.tap(find.text('Boné'));
    await tester.pumpAndSettle();
    await tester.tapButton('Excluir produto');
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    await openStore(tester, const CustomerTabBar());

    expect(catalog.deletedProducts, ['id-Boné']);
    expect(find.text('Boné'), findsNothing);
    expect(find.text('Nenhum produto na loja.'), findsOneWidget);
  });
}
