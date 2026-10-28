import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/get_fuels.dart';
import 'package:conecta/features/catalog/presentation/fuel_management_page.dart';
import 'package:conecta/features/catalog/presentation/totem_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  late List<Fuel?> opened;

  Future<void> pumpPage(
    WidgetTester tester,
    List<Fuel> fuels, {
    CupertinoThemeData? theme,
  }) async {
    opened = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) =>
              TotemCubit(getFuels: GetFuels(FakeCatalogRepository(fuels)))
                ..load(),
          child: FuelManagementPage(onOpen: opened.add),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final fuels = [
    fuel(
      'Etanol',
      '4.59',
      points: '1.5',
      updatedAt: DateTime(2026, 10, 28, 19, 30),
    ),
  ];

  testWidgets('shows the price and the points per liter of each fuel and the '
      'latest update (T39)', (tester) async {
    await pumpPage(tester, fuels);

    final tile = find.widgetWithText(CupertinoListTile, 'Etanol');

    expect(
      find.descendant(of: tile, matching: find.text(r'R$ 4,59')),
      findsOne,
    );
    expect(
      find.descendant(of: tile, matching: find.text('1,50 pontos por litro')),
      findsOne,
    );
    expect(find.text('Atualizado em 28/10/2026 às 19h30'), findsOneWidget);
  });

  testWidgets('opens a new fuel from "+"', (tester) async {
    await pumpPage(tester, []);

    await tester.tap(find.bySemanticsLabel('Adicionar combustível'));

    expect(opened, [null]);
  });

  testWidgets('opens the fuel to change it', (tester) async {
    await pumpPage(tester, fuels);

    await tester.tap(find.text('Etanol'));

    expect(opened.single?.name, 'Etanol');
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, fuels, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
