import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/presentation/temporary_password_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int doneTaps;

  Future<void> pumpPage(WidgetTester tester, {CupertinoThemeData? theme}) {
    doneTaps = 0;

    return tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: TemporaryPasswordPage(
          password: '123123',
          onDone: () => doneTaps++,
        ),
      ),
    );
  }

  testWidgets('shows the temporary password and how to pass it on (T35, '
      'RF41)', (tester) async {
    await pumpPage(tester);

    expect(find.text('123123'), findsOneWidget);
    expect(
      find.text(
        'Repasse esta senha ao novo operador. Ele vai trocá-la no primeiro '
        'login.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tells to pass on the password after a reset (HU22)', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: ConectaTheme.light(),
        home: TemporaryPasswordPage(
          password: '123123',
          instruction: TemporaryPasswordPage.afterReset,
          onDone: () {},
        ),
      ),
    );

    expect(
      find.text(
        'Repasse esta senha ao operador. Ele vai trocá-la no próximo login.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('finishes from "Concluir"', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Concluir'));
    await tester.pump();

    expect(doneTaps, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
