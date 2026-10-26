import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late bool? answer;

  Future<void> openDialog(
    WidgetTester tester, {
    CupertinoThemeData? theme,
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

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the dialog meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await openDialog(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      semantics.dispose();
    });
  }
}
