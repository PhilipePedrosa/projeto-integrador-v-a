import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/discount_types_cubit.dart';
import 'package:conecta/features/catalog/presentation/products_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_management_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/list_tile_alignment.dart';

void main() {
  late List<Product?> opened;
  late List<DiscountType?> openedDiscounts;
  final gasoline = fuel('Gasolina comum', '6.49');

  Future<void> pumpPage(
    WidgetTester tester,
    List<Product> products, {
    List<DiscountType> discountTypes = const [],
    CupertinoThemeData? theme,
  }) async {
    final repository = FakeCatalogRepository(
      [gasoline],
      products,
      discountTypes,
    );

    opened = [];
    openedDiscounts = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) =>
                  ProductsCubit(getProducts: GetProducts(repository))..load(),
            ),
            BlocProvider(
              create: (_) => DiscountTypesCubit(
                getDiscountTypes: GetDiscountTypes(repository),
              )..load(),
            ),
          ],
          child: StoreManagementPage(
            onOpenProduct: opened.add,
            onOpenDiscountType: openedDiscounts.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final products = [product('Boné', '250', price: '30')];

  testWidgets('centers the title of each row (RNF02)', (tester) async {
    await pumpPage(tester, products);

    expectListTileTitlesCentered(tester);
  });

  testWidgets('keeps a margin of 8 points above and below the image of each '
      'product (telas, principle 10)', (tester) async {
    await pumpPage(tester, products);

    final tile = tester.getRect(find.widgetWithText(CupertinoListTile, 'Boné'));
    final image = tester.getRect(
      find.descendant(
        of: find.widgetWithText(CupertinoListTile, 'Boné'),
        matching: find.byType(ProductImage),
      ),
    );

    expect(image.top - tile.top, greaterThanOrEqualTo(8));
    expect(tile.bottom - image.bottom, greaterThanOrEqualTo(8));
  });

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

  testWidgets('shows the amount, the fuel, the milestone, the validity and '
      'the accumulation of each discount (T37)', (tester) async {
    await pumpPage(
      tester,
      [],
      discountTypes: [
        discountType(gasoline),
        discountType(
          gasoline,
          amount: '50',
          milestone: '500',
          nonCumulative: true,
        ),
      ],
    );

    expect(find.text('Descontos de abastecimento'), findsOneWidget);
    expect(find.text(r'R$ 20,00 a cada 200,00 L'), findsOneWidget);
    expect(
      find.text('Gasolina comum, validade de 30 dias, acumula'),
      findsOneWidget,
    );
    expect(
      find.text('Gasolina comum, validade de 30 dias, não acumula'),
      findsOneWidget,
    );
  });

  testWidgets('adds and opens a type of discount', (tester) async {
    await pumpPage(tester, [], discountTypes: [discountType(gasoline)]);

    await tester.tap(find.text('Adicionar desconto'));
    await tester.tap(find.text(r'R$ 20,00 a cada 200,00 L'));

    expect(openedDiscounts.first, isNull);
    expect(openedDiscounts.last?.milestoneLiters.toString(), '200');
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
      await pumpPage(
        tester,
        products,
        discountTypes: [discountType(gasoline)],
        theme: theme,
      );

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
