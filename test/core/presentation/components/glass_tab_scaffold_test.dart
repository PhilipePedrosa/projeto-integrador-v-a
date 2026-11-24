import 'package:conecta/core/presentation/components/glass_tab_scaffold.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

const _items = [
  GlassTabItem(icon: CupertinoIcons.creditcard, label: 'Saldo'),
  GlassTabItem(icon: CupertinoIcons.bag, label: 'Loja'),
];

Widget _app({
  CupertinoThemeData? theme,
  CupertinoTabController? controller,
  TextScaler textScaler = TextScaler.noScaling,
  bool highContrast = false,
}) {
  return CupertinoApp(
    theme: theme ?? ConectaTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: textScaler, highContrast: highContrast),
      child: child!,
    ),
    home: GlassTabScaffold(
      items: _items,
      controller: controller,
      tabBuilder: (context, index) => _Tab(index),
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab(this.index);

  final int index;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        for (var row = 0; row < 40; row++)
          SizedBox(height: 44, child: Text('Aba $index, linha $row')),
      ],
    );
  }
}

GlassTabBar _bar(WidgetTester tester) {
  return tester.widget<GlassTabBar>(find.byType(GlassTabBar));
}

void main() {
  for (final (themeName, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $themeName theme, draws the tabs on a glass capsule '
        'with the same icons and labels (HT03, criterion 1)', (tester) async {
      await tester.pumpWidget(_app(theme: theme));

      final bar = _bar(tester);
      expect(bar.tabs.map((tab) => tab.label), ['Saldo', 'Loja']);
      expect(
        find.descendant(
          of: find.byType(GlassTabBar),
          matching: find.byIcon(CupertinoIcons.creditcard),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: find.byType(GlassTabBar),
          matching: find.byIcon(CupertinoIcons.bag),
        ),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('lets the content of the tab run under the glass, and keeps '
      'the last row above the bar (HT03, criterion 2)', (tester) async {
    await tester.pumpWidget(_app());

    final screen = tester.getRect(find.byType(GlassTabScaffold));
    final bar = tester.getRect(find.byType(GlassTabBar));
    expect(tester.getRect(find.byType(_Tab).first).bottom, screen.bottom);

    await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
    await tester.pumpAndSettle();

    final lastRow = tester.getRect(find.text('Aba 0, linha 39'));
    expect(lastRow.bottom, lessThanOrEqualTo(bar.top));
  });

  testWidgets('selecting a tab moves the glass indicator to it and shows its '
      'content (HT03, criterion 3)', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.text('Loja').first);
    await tester.pumpAndSettle();

    expect(_bar(tester).selectedIndex, 1);
    expect(find.text('Aba 1, linha 0'), findsOneWidget);
    expect(find.text('Aba 0, linha 0'), findsNothing);
  });

  testWidgets('a tab keeps its scroll when the user comes back to it '
      '(HT03, criterion 4)', (tester) async {
    await tester.pumpWidget(_app());
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    final scrolled = tester.getTopLeft(find.text('Aba 0, linha 20')).dy;

    await tester.tap(find.text('Loja').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saldo').first);
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('Aba 0, linha 20')).dy, scrolled);
  });

  testWidgets('the controller selects the tab', (tester) async {
    final controller = CupertinoTabController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller: controller));

    controller.index = 1;
    await tester.pumpAndSettle();

    expect(_bar(tester).selectedIndex, 1);
    expect(find.text('Aba 1, linha 0'), findsOneWidget);
  });

  testWidgets('with Increase Contrast on, the bar turns into a frosted panel '
      '(HT03, criterion 6)', (tester) async {
    await tester.pumpWidget(_app(highContrast: true));

    final data = GlassAccessibilityData.of(
      tester.element(find.byType(GlassTabBar)),
    );
    expect(data.reduceTransparency, isTrue);
  });

  for (final (themeName, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $themeName theme, the bar meets the contrast and tap '
        'target guidelines (HT03, criterion 6)', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(theme: theme));

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }

  testWidgets('the screen reader announces each tab with its name and its '
      'selected state (HT03, criterion 7)', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app());

    expect(
      tester.getSemantics(find.bySemanticsLabel('Saldo').first),
      containsSemantics(
        label: 'Saldo',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Loja').first),
      containsSemantics(
        label: 'Loja',
        isButton: true,
        hasSelectedState: true,
        isSelected: false,
      ),
    );
    semantics.dispose();
  });

  testWidgets('the labels follow the text size of the device without being '
      'cut (HT03, criterion 8)', (tester) async {
    await tester.pumpWidget(_app());
    final normal = tester.getSize(find.text('Loja').first).height;

    await tester.pumpWidget(_app(textScaler: const TextScaler.linear(2)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final label = find.text('Loja').first;
    expect(tester.getSize(label).height, greaterThan(normal * 1.5));
    expect(
      tester
          .getRect(find.byType(GlassTabBar))
          .contains(tester.getRect(label).bottomCenter - const Offset(0, 1)),
      isTrue,
    );
  });

  testWidgets('draws the simplified glass where the full effect is not '
      'available, as in the test engine, without errors (HT03, '
      'criterion 9)', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
