import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../support/app_dependencies.dart';

void main() {
  final tabBars = <(String, Widget, List<String>)>[
    (
      'administrator',
      const AdminTabBar(),
      ['Início', 'Usuários', 'Loja', 'Totem', 'Ajustes'],
    ),
    ('attendant', const AttendantTabBar(), ['Início', 'Totem', 'Ajustes']),
  ];

  Future<void> pump(
    WidgetTester tester,
    Widget tabBar,
    CupertinoThemeData theme,
  ) {
    return tester.pumpWidget(
      withDependencies(
        fakeDependencies(),
        CupertinoApp(theme: theme, home: tabBar),
      ),
    );
  }

  for (final (name, tabBar, labels) in tabBars) {
    testWidgets('the $name tab bar shows ${labels.join(', ')}, in this order '
        '(telas 6.1)', (tester) async {
      await pump(tester, tabBar, ConectaTheme.light());

      final positions = labels
          .map((label) => tester.getCenter(find.text(label).last).dx)
          .toList();

      expect(
        tester.widget<GlassTabBar>(find.byType(GlassTabBar)).tabs,
        hasLength(labels.length),
      );
      expect(positions, orderedEquals([...positions]..sort()));
    });

    testWidgets('the $name tab bar draws the icons 20% smaller than the '
        'system size', (tester) async {
      await pump(tester, tabBar, ConectaTheme.light());

      final icons = find.descendant(
        of: find.byType(GlassTabBar),
        matching: find.byType(Icon),
      );
      expect(
        icons.evaluate().map((icon) => (icon.widget as Icon).icon).toSet(),
        hasLength(labels.length),
      );
      for (final icon in icons.evaluate()) {
        expect(icon.size, const Size(24, 24));
      }
    });

    testWidgets('the $name tab bar opens on Início', (tester) async {
      await pump(tester, tabBar, ConectaTheme.light());

      expect(
        tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
        0,
      );
    });

    for (final (themeName, theme) in [
      ('light', ConectaTheme.light()),
      ('dark', ConectaTheme.dark()),
    ]) {
      testWidgets('in the $themeName theme, the $name tab bar meets the '
          'contrast and tap target guidelines', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, tabBar, theme);

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  }
}
