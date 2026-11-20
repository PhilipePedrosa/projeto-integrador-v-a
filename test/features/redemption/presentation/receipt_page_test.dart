import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/presentation/receipt_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';

void main() {
  late int finished;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    finished = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: ReceiptPage(receipt: sampleReceipt, onDone: () => finished++),
      ),
    );
  }

  testWidgets('shows the receipt with the number, the date, the hour, the '
      'customer, the operator, the items and the total (T32, RF31)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Resgate concluído'), findsOneWidget);
    expect(find.text('Comprovante de resgate'), findsOneWidget);
    expect(find.text('Nº 000412'), findsOneWidget);
    expect(find.text('17/10/2026, 14h32'), findsOneWidget);
    expect(find.text('Maria S.'), findsOneWidget);
    expect(find.text('João P.'), findsOneWidget);
    expect(find.text('1× Lavagem simples'), findsOneWidget);
    expect(
      find.text('1× Desconto de R\$ 20,00, gasolina comum'),
      findsOneWidget,
    );
    expect(find.text('Desconto'), findsOneWidget);
    expect(find.text('80,00 pts'), findsNWidgets(2));
  });

  testWidgets('finishes from "Concluir"', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Concluir'));

    expect(finished, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the receipt meets the contrast and tap '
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
