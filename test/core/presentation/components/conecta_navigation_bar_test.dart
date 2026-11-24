import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

Widget _app(
  Widget home, {
  CupertinoThemeData? theme,
  bool highContrast = false,
}) {
  return CupertinoApp(
    theme: theme ?? ConectaTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(highContrast: highContrast),
      child: child!,
    ),
    home: home,
  );
}

Widget _page({
  String title = 'Usuários',
  VoidCallback? onEdit,
  bool automaticallyImplyLeading = true,
}) {
  return CupertinoPageScaffold(
    navigationBar: ConectaNavigationBar(
      title: title,
      automaticallyImplyLeading: automaticallyImplyLeading,
      actions: [
        if (onEdit != null) BarButton.text('Editar', onPressed: onEdit),
      ],
    ),
    child: ListView(
      children: [
        for (var row = 0; row < 30; row++)
          SizedBox(height: 44, child: Text('Linha $row')),
      ],
    ),
  );
}

Future<void> _push(
  WidgetTester tester,
  Widget page, {
  bool fullscreenDialog = false,
}) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.push(
    CupertinoPageRoute<void>(
      fullscreenDialog: fullscreenDialog,
      builder: (_) => page,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the title over a transparent bar, with the content '
      'running under it (HT03, criterion 5)', (tester) async {
    await tester.pumpWidget(_app(_page()));

    final appBar = tester.widget<GlassAppBar>(find.byType(GlassAppBar));
    expect(appBar.backgroundColor.a, 0);
    expect(find.text('Usuários'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(ListView)).dy,
      tester.getTopLeft(find.byType(ConectaNavigationBar)).dy,
    );
    expect(
      tester.getTopLeft(find.text('Linha 0')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(GlassAppBar)).dy),
    );
  });

  testWidgets('draws the buttons of the bar as glass buttons that keep their '
      'actions (HT03, criterion 5)', (tester) async {
    var edits = 0;
    await tester.pumpWidget(_app(_page(onEdit: () => edits++)));

    expect(
      find.ancestor(
        of: find.text('Editar'),
        matching: find.byType(GlassButton),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();

    expect(edits, 1);
  });

  testWidgets('a pushed page shows a glass Voltar button that goes back '
      '(HT03, criterion 5)', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(_page()));
    expect(find.byType(ConectaBackButton), findsNothing);

    await _push(tester, _page(title: 'Detalhe do operador'));
    expect(
      find.ancestor(
        of: find.byType(ConectaBackButton),
        matching: find.byType(ConectaNavigationBar),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Voltar'), findsOneWidget);

    await tester.tap(find.byType(ConectaBackButton));
    await tester.pumpAndSettle();

    expect(find.text('Detalhe do operador'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a page opened as a dialog shows a glass Fechar button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(_page()));

    await _push(
      tester,
      _page(title: 'Resgatar pontos'),
      fullscreenDialog: true,
    );
    expect(find.bySemanticsLabel('Fechar'), findsOneWidget);

    await tester.tap(find.byType(ConectaBackButton));
    await tester.pumpAndSettle();

    expect(find.text('Resgatar pontos'), findsNothing);
    semantics.dispose();
  });

  testWidgets('the back button can run the action of the page', (tester) async {
    var backs = 0;
    await tester.pumpWidget(
      _app(
        CupertinoPageScaffold(
          navigationBar: ConectaNavigationBar(
            title: 'Criar conta',
            leading: ConectaBackButton(onPressed: () => backs++),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );

    await tester.tap(find.byType(ConectaBackButton));
    await tester.pumpAndSettle();

    expect(backs, 1);
  });

  testWidgets('does not show the back button when the page asks so', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_page()));

    await _push(tester, _page(automaticallyImplyLeading: false));

    expect(find.byType(ConectaBackButton), findsNothing);
  });

  testWidgets('with Increase Contrast on, the bar turns into an opaque panel '
      'and the content starts below it (HT03, criterion 6)', (tester) async {
    await tester.pumpWidget(_app(_page(), highContrast: true));

    final appBar = tester.widget<GlassAppBar>(find.byType(GlassAppBar));
    expect(appBar.backgroundColor.a, 1);
    expect(
      tester.getTopLeft(find.byType(ListView)).dy,
      tester.getBottomLeft(find.byType(ConectaNavigationBar)).dy,
    );
  });

  for (final (themeName, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $themeName theme, the bar meets the contrast and tap '
        'target guidelines (HT03, criterion 6)', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(_page(onEdit: () {}), theme: theme));
      await _push(tester, _page(title: 'Detalhe', onEdit: () {}));

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }

  testWidgets('the title and the buttons follow the text size of the device '
      'without being cut (HT03, criterion 8)', (tester) async {
    await tester.pumpWidget(_app(_page(onEdit: () {})));
    final title = tester.getSize(find.text('Usuários')).height;
    final button = tester.getSize(find.text('Editar')).height;

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app(_page(onEdit: () {})));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('Usuários')).height, greaterThan(title));
    expect(tester.getSize(find.text('Editar')).height, greaterThan(button));
    final bar = tester.getRect(find.byType(GlassAppBar));
    expect(
      bar.contains(
        tester.getRect(find.text('Usuários')).bottomCenter - const Offset(0, 1),
      ),
      isTrue,
    );
    final glass = tester.getRect(
      find.ancestor(
        of: find.text('Editar'),
        matching: find.byType(GlassButton),
      ),
    );
    expect(
      glass.contains(
        tester.getRect(find.text('Editar')).topLeft + const Offset(1, 1),
      ),
      isTrue,
    );
    expect(
      glass.contains(
        tester.getRect(find.text('Editar')).bottomRight - const Offset(1, 1),
      ),
      isTrue,
    );
  });

  testWidgets('a large title scrolls away and the bar shows the title in its '
      'place', (tester) async {
    await tester.pumpWidget(_app(const _LargeTitlePage()));

    expect(find.text('Saldo'), findsWidgets);
    final largeTitle = find.descendant(
      of: find.byType(ConectaLargeTitle),
      matching: find.text('Saldo'),
    );
    final barBottom = tester.getBottomLeft(find.byType(GlassAppBar)).dy;
    expect(tester.getTopLeft(largeTitle).dy, greaterThanOrEqualTo(barBottom));

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(largeTitle.hitTestable(), findsNothing);
    final barTitle = find.descendant(
      of: find.byType(GlassAppBar),
      matching: find.text('Saldo'),
    );
    expect(barTitle, findsOneWidget);
  });

  testWidgets('draws the simplified glass where the full effect is not '
      'available, as in the test engine, without errors (HT03, '
      'criterion 9)', (tester) async {
    await tester.pumpWidget(_app(_page(onEdit: () {})));
    await _push(tester, _page(title: 'Detalhe'));

    expect(find.byType(GlassAppBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _LargeTitlePage extends StatefulWidget {
  const _LargeTitlePage();

  @override
  State<_LargeTitlePage> createState() => _LargeTitlePageState();
}

class _LargeTitlePageState extends State<_LargeTitlePage> {
  final _title = GlassLargeTitleController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: ConectaNavigationBar(
        title: 'Saldo',
        largeTitleController: _title,
      ),
      child: CustomScrollView(
        controller: _title.scrollController,
        slivers: [
          ConectaLargeTitle('Saldo', controller: _title),
          SliverList.list(
            children: [
              for (var row = 0; row < 30; row++)
                SizedBox(height: 44, child: Text('Linha $row')),
            ],
          ),
        ],
      ),
    );
  }
}
