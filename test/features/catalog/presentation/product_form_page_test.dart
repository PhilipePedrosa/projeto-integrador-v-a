import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/product_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/product_form_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeCatalogRepository repository;
  late int finished;

  Future<void> pumpPage(
    WidgetTester tester, {
    Product? editing,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeCatalogRepository();
    finished = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => ProductFormCubit(
            manageCatalog: ManageCatalog(repository),
            imagePicker: FakeProductImagePicker(pickedImage),
            product: editing,
          ),
          child: ProductFormPage(onDone: () => finished++),
        ),
      ),
    );
  }

  testWidgets('asks for the name, the image, the price and the points cost of '
      'a new product (T38)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Novo produto'), findsOneWidget);
    expect(find.text('Escolher imagem'), findsOneWidget);
    expect(find.widgetWithText(CupertinoTextFormFieldRow, 'Preço'), findsOne);
    expect(
      find.widgetWithText(CupertinoTextFormFieldRow, 'Custo em pontos'),
      findsOne,
    );
    expect(find.text('Excluir produto'), findsNothing);
  });

  testWidgets('saves the product with the chosen image and finishes', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tapButton('Escolher imagem');
    await tester.fill('Nome', 'Caneca');
    await tester.fill('Preço', '20');
    await tester.fill('Custo em pontos', '180');
    await tester.tapButton('Salvar');

    expect(repository.savedProducts.single.$2, same(pickedImage));
    expect(finished, 1);
  });

  testWidgets('shows the missing image', (tester) async {
    await pumpPage(tester);

    await tester.fill('Nome', 'Caneca');
    await tester.fill('Preço', '20');
    await tester.fill('Custo em pontos', '180');
    await tester.tapButton('Salvar');

    expect(find.text('Escolha a imagem do produto.'), findsOneWidget);
  });

  group('deletion (RN64)', () {
    Future<void> askToDelete(WidgetTester tester) async {
      await pumpPage(tester, editing: product('Boné', '250'));
      await tester.tapButton('Excluir produto');
    }

    testWidgets('deletes nothing without the confirmation', (tester) async {
      await askToDelete(tester);

      expect(find.text('Excluir produto?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repository.deletedProducts, isEmpty);
      expect(finished, 0);
    });

    testWidgets('deletes the product after the confirmation', (tester) async {
      await askToDelete(tester);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(repository.deletedProducts, ['id-Boné']);
      expect(finished, 1);
    });
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, editing: product('Boné', '250'), theme: theme);

      await tester.fill('Nome', ' ');
      await tester.tapButton('Salvar');

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
