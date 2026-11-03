import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_products.dart';
import 'package:conecta/features/catalog/presentation/store_cubit.dart';
import 'package:conecta/features/catalog/presentation/store_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  Future<void> pumpPage(
    WidgetTester tester,
    List<Product> products, {
    CupertinoThemeData? theme,
  }) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => StoreCubit(
            getProducts: GetProducts(FakeCatalogRepository([], products)),
          )..load(),
          child: const StorePage(),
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
    expect(find.textContaining(r'R$'), findsNothing);
    expect(find.byType(Image), findsNWidgets(2));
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
      await pumpPage(tester, products, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
