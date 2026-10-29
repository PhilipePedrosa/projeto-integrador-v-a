import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_management_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  late List<Product?> opened;

  Future<void> pumpPage(
    WidgetTester tester,
    List<Product> products, {
    CupertinoThemeData? theme,
  }) async {
    opened = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => StoreCubit(
            getProducts: GetProducts(FakeCatalogRepository([], products)),
          )..load(),
          child: StoreManagementPage(onOpenProduct: opened.add),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final products = [product('Boné', '250', price: '30')];

  testWidgets('shows the products with the price and the points cost (T37)', (
    tester,
  ) async {
    await pumpPage(tester, products);

    final tile = find.widgetWithText(CupertinoListTile, 'Boné');

    expect(find.text('Loja'), findsOneWidget);
    expect(find.text('Produtos'), findsOneWidget);
    expect(
      find.descendant(of: tile, matching: find.text('250,00 pontos')),
      findsOne,
    );
    expect(
      find.descendant(of: tile, matching: find.text(r'R$ 30,00')),
      findsOne,
    );
  });

  testWidgets('adds a product', (tester) async {
    await pumpPage(tester, []);

    await tester.tap(find.text('Adicionar produto'));

    expect(opened, [null]);
  });

  testWidgets('opens the product to change it', (tester) async {
    await pumpPage(tester, products);

    await tester.tap(find.text('Boné'));

    expect(opened.single?.name, 'Boné');
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, products, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
