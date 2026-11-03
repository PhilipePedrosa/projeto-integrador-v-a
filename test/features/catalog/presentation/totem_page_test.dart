import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/presentation/totem_cubit.dart';
import 'package:conecta/features/catalog/presentation/totem_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  Future<void> pumpPage(
    WidgetTester tester,
    List<Fuel> fuels, {
    CupertinoThemeData? theme,
  }) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) =>
              TotemCubit(getFuels: GetFuels(FakeCatalogRepository(fuels)))
                ..load(),
          child: const TotemPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final fuels = [
    fuel('Etanol', '4.59', updatedAt: DateTime(2026, 10, 27, 9, 10)),
    fuel('Gasolina comum', '6.49', updatedAt: DateTime(2026, 10, 27, 14)),
  ];

  testWidgets('shows the price per liter of each fuel and, below the list, the '
      'date and the hour of the latest update (T17, HU16 criterion 1)', (
    tester,
  ) async {
    await pumpPage(tester, fuels);

    expect(find.text('Totem de preços'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(CupertinoListTile, 'Etanol'),
        matching: find.text(r'R$ 4,59'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.widgetWithText(CupertinoListTile, 'Gasolina comum'),
        matching: find.text(r'R$ 6,49'),
      ),
      findsOneWidget,
    );

    final footer = find.text('Atualizado em 27/10/2026 às 14h');

    expect(footer, findsOneWidget);
    expect(
      tester.getTopLeft(footer).dy,
      greaterThan(
        tester
            .getBottomLeft(
              find.widgetWithText(CupertinoListTile, 'Gasolina comum'),
            )
            .dy,
      ),
    );
  });

  testWidgets('tells when there is no fuel', (tester) async {
    await pumpPage(tester, []);

    expect(find.text('Nenhum combustível cadastrado.'), findsOneWidget);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast guideline', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, fuels, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
