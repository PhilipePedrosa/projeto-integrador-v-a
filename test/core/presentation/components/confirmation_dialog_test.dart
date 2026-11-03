import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late bool? answer;

  Future<void> openDialog(
    WidgetTester tester, {
    CupertinoThemeData? theme,
    bool destructive = false,
  }) async {
    answer = null;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: Builder(
          builder: (context) => CupertinoButton(
            onPressed: () async => answer = await showConfirmation(
              context,
              title: 'Abrir no navegador?',
              content: 'O link será aberto no navegador.',
              cancelLabel: 'Cancelar',
              confirmLabel: 'Abrir',
              destructive: destructive,
            ),
            child: const Text('Perguntar'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Perguntar'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the title, the content and both actions', (tester) async {
    await openDialog(tester);

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.text('Abrir no navegador?'), findsOneWidget);
    expect(find.text('O link será aberto no navegador.'), findsOneWidget);
  });

  testWidgets('answers yes to the confirmation and no to the cancellation', (
    tester,
  ) async {
    await openDialog(tester);
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(answer, isTrue);

    await openDialog(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(answer, isFalse);
  });

  testWidgets('marks the confirmation of a destructive action (telas 1.4)', (
    tester,
  ) async {
    await openDialog(tester, destructive: true);

    final confirm = tester.widget<CupertinoDialogAction>(
      find.widgetWithText(CupertinoDialogAction, 'Abrir'),
    );

    expect(confirm.isDestructiveAction, isTrue);
  });

  for (final (name, theme, destructive) in [
    ('light', ConectaTheme.light(), false),
    ('dark', ConectaTheme.dark(), false),
    ('light', ConectaTheme.light(), true),
    ('dark', ConectaTheme.dark(), true),
  ]) {
    testWidgets('in the $name theme, the ${destructive ? 'destructive ' : ''}'
        'dialog meets the contrast and tap target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await openDialog(tester, theme: theme, destructive: destructive);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      semantics.dispose();
    });
  }
}
