import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/presentation/redemption_not_completed_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late int acted;

  Future<void> pumpPage(
    WidgetTester tester,
    String? reason, {
    CupertinoThemeData? theme,
  }) async {
    acted = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: RedemptionNotCompletedPage(
          reason: reason,
          actionLabel: 'Voltar aos itens',
          onAction: () => acted++,
        ),
      ),
    );
  }

  for (final (reason, message) in [
    (
      'insufficient_points',
      'O saldo de pontos é insuficiente para os itens escolhidos.',
    ),
    ('expired_discount', 'Um desconto escolhido venceu.'),
    ('refused', 'O cliente recusou o resgate.'),
    ('cancelled', 'O operador cancelou o resgate.'),
    (null, 'O resgate não pôde ser concluído.'),
  ]) {
    testWidgets('tells the reason "$reason" and that nothing was debited '
        '(T50, RF32)', (tester) async {
      await pumpPage(tester, reason);

      expect(find.text('Resgate não concluído'), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(find.text('Nada foi debitado.'), findsOneWidget);
    });
  }

  testWidgets('runs the action of the button', (tester) async {
    await pumpPage(tester, 'cancelled');

    await tester.tap(find.text('Voltar aos itens'));

    expect(acted, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(tester, 'refused', theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
