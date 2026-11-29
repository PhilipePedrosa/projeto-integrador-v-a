import 'package:conecta/core/domain/fuel_volume.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_page.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/sign_up_driver.dart';
import '../../../support/wallet_fakes.dart';

void main() {
  final ethanolDiscount = discountType(ethanol);
  var orders = <RedemptionCart>[];

  Future<void> pumpPage(
    WidgetTester tester,
    List<Product> products, {
    CupertinoThemeData? theme,
    Wallet? wallet,
  }) async {
    final catalog = FakeCatalogRepository([], products, [
      everyTwoHundredLiters,
      ethanolDiscount,
    ]);

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => StoreCubit(
            getProducts: GetProducts(catalog),
            getDiscountTypes: GetDiscountTypes(catalog),
            walletRepository: FakeWalletRepository(stored: wallet),
            now: () => DateTime(2026, 11, 12, 20),
          )..load(),
          child: StorePage(onRedeem: orders.add),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final products = [product('Boné', '250'), product('Caneca', '180.5')];

  testWidgets('shows the grid of products with the image, the name and the '
      'points cost, without any value in reais (T15, RN34)', (tester) async {
    await pumpPage(tester, products);

    expect(
      find.descendant(
        of: find.byType(ConectaLargeTitle),
        matching: find.text('Loja de pontos'),
      ),
      findsOneWidget,
    );
    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('Boné'), findsOneWidget);
    expect(find.text('250,00 pontos'), findsOneWidget);
    expect(find.text('180,50 pontos'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(GridView),
        matching: find.textContaining(r'R$'),
      ),
      findsNothing,
    );
    expect(find.byType(Image), findsNWidgets(2));
  });

  testWidgets('shows the points below the title and the liters missing for '
      'the next discount of each type (criterion 1, T15)', (tester) async {
    await pumpPage(
      tester,
      products,
      wallet: Wallet(
        points: Decimal.parse('248.50'),
        fuelVolumes: [FuelVolume(fuel: gasoline, liters: Decimal.parse('291'))],
        discounts: const [],
      ),
    );

    expect(find.text('248,50 pontos'), findsOneWidget);
    expect(find.text('Descontos de abastecimento'), findsOneWidget);
    expect(find.text('Faltam 109,00 L'), findsOneWidget);
    expect(find.text('Faltam 200,00 L'), findsOneWidget);
    expect(find.text('Etanol'), findsOneWidget);
  });

  testWidgets('shows the available discount with the value, the fuel and '
      'the validity (criterion 2, RF19)', (tester) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    expect(find.text('Disponível'), findsOneWidget);
    expect(find.text('Gasolina comum, válido até 12/12/2026'), findsOneWidget);
    expect(find.text('Desconto de R\$ 20,00'), findsNWidgets(3));
  });

  testWidgets('opens the item of the store with the points after the '
      'redemption (T16)', (tester) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    await tester.ensureVisible(find.text('Caneca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Caneca'));
    await tester.pumpAndSettle();

    expect(find.text('Valor de referência: R\$ 30,00'), findsOneWidget);
    expect(find.text('180,50 pts'), findsOneWidget);
    expect(find.text('248,50 pts'), findsOneWidget);
    expect(find.text('68,00 pts'), findsOneWidget);
    expect(
      find.text(
        'O resgate é feito no posto. Adicione o item ao pedido e toque em '
        'Resgatar pontos, na loja, perto do frentista.',
      ),
      findsOneWidget,
    );
  });

  Future<void> reveal(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      100,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text(text), findsOneWidget);
  }

  Future<void> openItem(WidgetTester tester, String name) async {
    await tester.scrollUntilVisible(
      find.text(name),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text(name)),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  Future<void> lessOne(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.byIcon(CupertinoIcons.minus_circle),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.minus_circle));
    await tester.pump();
  }

  Future<void> addToOrder(
    WidgetTester tester,
    String name, {
    int more = 0,
  }) async {
    await openItem(tester, name);
    for (var i = 0; i < more; i++) {
      await tester.scrollUntilVisible(
        find.byIcon(CupertinoIcons.plus_circle),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(CupertinoIcons.plus_circle));
      await tester.pump();
    }
    await tester.tapButton('Adicionar ao pedido');
  }

  testWidgets('the customer chooses products and discounts, and the store '
      'shows the total of the order and "Resgatar pontos" (HU37 criterion 2)', (
    tester,
  ) async {
    orders = [];
    await pumpPage(tester, products, wallet: sampleWallet);

    await tester.tap(find.text('Disponível'));
    await tester.pumpAndSettle();

    expect(find.text('No pedido'), findsOneWidget);

    await addToOrder(tester, 'Caneca');
    await reveal(tester, '1× no pedido');

    expect(find.text('2 itens · 180,50 pontos'), findsOneWidget);

    await tester.tapButton('Resgatar pontos');

    expect(orders.single.total, Decimal.parse('180.5'));
    expect(orders.single.discounts, hasLength(1));
  });

  testWidgets('the item of the store changes the quantity before adding it '
      'to the order (T16, HU37 criterion 2)', (tester) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    await addToOrder(tester, 'Caneca', more: 1);
    await reveal(tester, '2× no pedido');
    expect(find.text('2 itens · 361,00 pontos'), findsOneWidget);
  });

  testWidgets('the balance after the redemption counts every unit of the '
      'item (T16, RN38A)', (tester) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    await openItem(tester, 'Caneca');
    await tester.scrollUntilVisible(
      find.byIcon(CupertinoIcons.plus_circle),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byIcon(CupertinoIcons.plus_circle));
    await tester.pump();

    expect(find.text('Pontos que faltam'), findsOneWidget);
    expect(find.text('112,50 pts'), findsOneWidget);
  });

  testWidgets('the balance after the redemption discounts the other items '
      'of the order (T16, RN38A)', (tester) async {
    await pumpPage(tester, [
      ...products,
      product('Chaveiro', '20'),
    ], wallet: sampleWallet);

    await addToOrder(tester, 'Chaveiro');
    await openItem(tester, 'Caneca');

    expect(find.text('Saldo após o resgate'), findsOneWidget);
    expect(find.text('48,00 pts'), findsOneWidget);
  });

  testWidgets('HU39 criterion 1: the quantity goes to zero, the button '
      'becomes "Remover do pedido", and the product leaves the order', (
    tester,
  ) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    await addToOrder(tester, 'Caneca');
    await openItem(tester, 'Caneca');
    await lessOne(tester);

    expect(find.text('0'), findsOneWidget);
    expect(find.text('Adicionar ao pedido'), findsNothing);

    await tester.tapButton('Remover do pedido');

    expect(find.text('1× no pedido'), findsNothing);
    expect(
      find.widgetWithText(CupertinoButton, 'Resgatar pontos'),
      findsNothing,
    );
  });

  testWidgets('the quantity of a product out of the order stays at one or '
      'more (HU39 criterion 1)', (tester) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    await openItem(tester, 'Caneca');
    await lessOne(tester);

    expect(find.text('1'), findsOneWidget);
    expect(find.text('Remover do pedido'), findsNothing);
  });

  testWidgets('HU39 criterion 2: "Limpar" in the bar of the order empties '
      'the order, and the bar leaves', (tester) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    await addToOrder(tester, 'Caneca', more: 1);
    await tester.tapButton('Limpar');

    expect(find.text('2 itens · 361,00 pontos'), findsNothing);
    expect(find.text('2× no pedido'), findsNothing);
    expect(
      find.widgetWithText(CupertinoButton, 'Resgatar pontos'),
      findsNothing,
    );
  });

  testWidgets('disables "Resgatar pontos" and warns when the order passes '
      'the balance (HU37 criterion 3, RN38A)', (tester) async {
    orders = [];
    await pumpPage(tester, products, wallet: sampleWallet);

    await addToOrder(tester, 'Boné');

    expect(
      find.text('Os seus pontos não bastam para este pedido.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(CupertinoButton, 'Resgatar pontos'));
    await tester.pumpAndSettle();

    expect(orders, isEmpty);
  });

  testWidgets('tells the points missing when the balance is not enough', (
    tester,
  ) async {
    await pumpPage(tester, products, wallet: sampleWallet);

    await tester.ensureVisible(find.text('Boné'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boné'));
    await tester.pumpAndSettle();

    expect(find.text('Pontos que faltam'), findsOneWidget);
    expect(find.text('1,50 pts'), findsOneWidget);
  });

  testWidgets('tells when the store has no product', (tester) async {
    await pumpPage(tester, []);

    expect(find.text('Nenhum produto na loja.'), findsOneWidget);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast guideline', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, products, theme: theme, wallet: sampleWallet);

      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.ensureVisible(find.text('Caneca'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Caneca'));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
