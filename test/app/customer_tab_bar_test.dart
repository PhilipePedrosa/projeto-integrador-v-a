import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../support/app_dependencies.dart';
import '../support/wallet_fakes.dart';

Widget _withTheme(
  CupertinoThemeData theme, {
  FakeWalletRepository? walletRepository,
}) {
  return withDependencies(
    fakeDependencies(walletRepository: walletRepository),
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

  testWidgets('draws the tab icons 20% smaller than the system size', (
    tester,
  ) async {
    await tester.pumpWidget(_withTheme(ConectaTheme.light()));

    final icons = find.descendant(
      of: find.byType(GlassTabBar),
      matching: find.byType(Icon),
    );
    expect(
      icons.evaluate().map((icon) => (icon.widget as Icon).icon).toSet(),
      hasLength(5),
    );
    for (final icon in icons.evaluate()) {
      expect(icon.size, const Size(24, 24));
    }
  });

  testWidgets('opens on the Saldo tab', (tester) async {
    await tester.pumpWidget(_withTheme(ConectaTheme.light()));

    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      0,
    );
  });

  testWidgets('the Saldo tab shows the balance of the customer (HU13)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _withTheme(
        ConectaTheme.light(),
        walletRepository: FakeWalletRepository(stored: sampleWallet),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pontos disponíveis'), findsOneWidget);
    expect(find.text('248,50'), findsOneWidget);
  });

  testWidgets('tapping Totem makes it the active tab', (tester) async {
    await tester.pumpWidget(_withTheme(ConectaTheme.light()));

    await tester.tap(find.text('Totem').last);
    await tester.pumpAndSettle();

    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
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
