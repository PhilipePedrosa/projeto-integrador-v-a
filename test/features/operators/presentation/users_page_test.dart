import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/presentation/users_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('adds an operator from "+" in the navigation bar (T33)', (
    tester,
  ) async {
    var adds = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: ConectaTheme.light(),
        home: UsersPage(onAdd: () => adds++),
      ),
    );

    expect(find.text('Usuários'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Adicionar operador'));

    expect(adds, 1);
  });

  testWidgets('meets the tap target guidelines', (tester) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      CupertinoApp(
        theme: ConectaTheme.light(),
        home: UsersPage(onAdd: () {}),
      ),
    );

    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantics.dispose();
  });
}
