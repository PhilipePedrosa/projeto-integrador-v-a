import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';

Widget _withTheme(CupertinoThemeData theme) {
  return withDependencies(
    fakeDependencies(),
    CupertinoApp(theme: theme, home: const CustomerTabBar()),
  );
}

void main() {
  testWidgets(
    'shows the Saldo, Loja, Totem, Perfil and Ajustes tabs, in this order',
    (tester) async {
      await tester.pumpWidget(_withTheme(ConectaTheme.light()));

      final labels = ['Saldo', 'Loja', 'Totem', 'Perfil', 'Ajustes'];
      final positions = labels
          .map((label) => tester.getCenter(find.text(label).last).dx)
          .toList();

      expect(positions, orderedEquals([...positions]..sort()));
    },
  );

  testWidgets('opens on the Saldo tab', (tester) async {
    await tester.pumpWidget(_withTheme(ConectaTheme.light()));

    expect(
      tester.widget<CupertinoTabBar>(find.byType(CupertinoTabBar)).currentIndex,
      0,
    );
  });

  testWidgets('tapping Totem makes it the active tab', (tester) async {
    await tester.pumpWidget(_withTheme(ConectaTheme.light()));

    await tester.tap(find.text('Totem').last);
    await tester.pumpAndSettle();

    expect(
      tester.widget<CupertinoTabBar>(find.byType(CupertinoTabBar)).currentIndex,
      2,
    );
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets(
      'in the $name theme, the tab bar meets contrast and tap target guidelines',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(_withTheme(theme));

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      },
    );
  }
}
