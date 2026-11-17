import 'package:conecta/core/domain/fuel_volume.dart';
import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_page.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/sign_up_driver.dart';
import '../../../support/wallet_fakes.dart';

void main() {
  final ethanolDiscount = discountType(ethanol);
  var redemptions = 0;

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
          child: StorePage(onRedeem: () => redemptions++),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final products = [product('Boné', '250'), product('Caneca', '180.5')];

  testWidgets('shows the grid of products with the image, the name and the '
      'points cost, without any value in reais (T15, RN34)', (tester) async {
    await pumpPage(tester, products);

    expect(find.text('Loja de pontos'), findsOneWidget);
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
        'O resgate é feito no posto. Toque em Resgatar pontos perto do '
        'frentista e confirme no seu aparelho.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('starts the redemption from the item of the store (T16, HU29)', (
    tester,
  ) async {
    redemptions = 0;
    await pumpPage(tester, products, wallet: sampleWallet);

    await tester.ensureVisible(find.text('Caneca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Caneca'));
    await tester.pumpAndSettle();
    await tester.tapButton('Resgatar pontos');

    expect(redemptions, 1);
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
