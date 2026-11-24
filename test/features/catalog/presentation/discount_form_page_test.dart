import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/discount_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/discount_form_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/sign_up_driver.dart';
import '../../../support/list_tile_alignment.dart';

void main() {
  final gasoline = fuel('Gasolina comum', '6.49');
  late FakeCatalogRepository repository;
  late int finished;

  Future<void> pumpPage(
    WidgetTester tester, {
    DiscountType? editing,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeCatalogRepository([gasoline]);
    finished = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => DiscountFormCubit(
            manageCatalog: ManageCatalog(repository),
            getFuels: GetFuels(repository),
            discountType: editing,
          )..load(),
          child: DiscountFormPage(onDone: () => finished++),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> chooseFuel(WidgetTester tester) async {
    await tester.tap(find.text('Combustível'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gasolina comum').last);
    await tester.pumpAndSettle();
  }

  testWidgets('centers the title of each row (RNF02)', (tester) async {
    await pumpPage(tester);

    expectListTileTitlesCentered(tester);
  });

  testWidgets('asks for the amount, the fuel, the milestone, the validity and '
      'the accumulation (T41)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Novo desconto'), findsOneWidget);
    expect(find.widgetWithText(CupertinoTextFormFieldRow, 'Valor'), findsOne);
    expect(
      find.widgetWithText(CupertinoTextFormFieldRow, 'Litragem do marco'),
      findsOne,
    );
    expect(
      find.widgetWithText(CupertinoTextFormFieldRow, 'Validade em dias'),
      findsOne,
    );
    expect(find.text('Não acumula'), findsOneWidget);
    expect(find.text('Excluir desconto'), findsNothing);
  });

  testWidgets('chooses the fuel in a list and saves the type', (tester) async {
    await pumpPage(tester);

    await tester.fill('Valor', '20');
    await chooseFuel(tester);
    await tester.fill('Litragem do marco', '200');
    await tester.fill('Validade em dias', '30');
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.tapButton('Salvar');

    expect(repository.savedDiscountTypes.single.fuelId, 'id-Gasolina comum');
    expect(repository.savedDiscountTypes.single.nonCumulative, isTrue);
    expect(finished, 1);
  });

  testWidgets('shows the missing fuel', (tester) async {
    await pumpPage(tester);

    await tester.fill('Valor', '20');
    await tester.fill('Litragem do marco', '200');
    await tester.fill('Validade em dias', '30');
    await tester.tapButton('Salvar');

    expect(find.text('Escolha o combustível.'), findsOneWidget);
  });

  group('deletion (RN64)', () {
    Future<void> askToDelete(WidgetTester tester) async {
      await pumpPage(tester, editing: discountType(gasoline));
      await tester.tapButton('Excluir desconto');
    }

    testWidgets('deletes nothing without the confirmation', (tester) async {
      await askToDelete(tester);

      expect(find.text('Excluir desconto?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repository.deletedDiscountTypes, isEmpty);
    });

    testWidgets('deletes the type after the confirmation', (tester) async {
      await askToDelete(tester);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(repository.deletedDiscountTypes, ['id-Gasolina comum-200']);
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
      await pumpPage(tester, editing: discountType(gasoline), theme: theme);

      await tester.fill('Valor', '0');
      await tester.tapButton('Salvar');

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
