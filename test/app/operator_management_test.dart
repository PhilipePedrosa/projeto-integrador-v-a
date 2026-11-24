import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/operators_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeOperatorRepository operators;

  Future<void> openUsers(WidgetTester tester) async {
    operators = FakeOperatorRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(operatorRepository: operators),
        const CupertinoApp(home: AdminTabBar()),
      ),
    );
    await tester.tap(find.text('Usuários').last);
    await tester.pumpAndSettle();
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.tap(find.byType(ConectaBackButton));
    await tester.pumpAndSettle();
  }

  testWidgets('HU21 criterion 1: the filter "Ativos / Inativos" shows only '
      'the operators of that situation', (tester) async {
    await openUsers(tester);

    expect(find.text('João Pereira'), findsOneWidget);
    expect(find.text('Carlos Mendes'), findsNothing);

    await tester.tap(find.text('Inativos'));
    await tester.pumpAndSettle();

    expect(find.text('Carlos Mendes'), findsOneWidget);
    expect(find.text('João Pereira'), findsNothing);
  });

  testWidgets('HU21 criterion 2: the confirmed inactivation takes the '
      'operator out of the active ones', (tester) async {
    await openUsers(tester);

    await tester.tap(find.text('João Pereira'));
    await tester.pumpAndSettle();
    await tester.tapButton('Inativar operador');
    await tester.tap(find.text('Inativar'));
    await tester.pumpAndSettle();

    expect(operators.changes, ['inactivate op-joao']);

    await goBack(tester);

    expect(find.text('João Pereira'), findsNothing);

    await tester.tap(find.text('Inativos'));
    await tester.pumpAndSettle();

    expect(find.text('João Pereira'), findsOneWidget);
  });

  testWidgets('HU21 criterion 3: the reactivated operator goes back to the '
      'active ones', (tester) async {
    await openUsers(tester);

    await tester.tap(find.text('Inativos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carlos Mendes'));
    await tester.pumpAndSettle();
    await tester.tapButton('Reativar operador');
    await tester.tap(find.text('Reativar'));
    await tester.pumpAndSettle();
    await goBack(tester);

    expect(operators.changes, ['reactivate op-carlos']);
    expect(find.text('Carlos Mendes'), findsNothing);

    await tester.tap(find.text('Ativos'));
    await tester.pumpAndSettle();

    expect(find.text('Carlos Mendes'), findsOneWidget);
  });

  testWidgets('RF38: the edition changes the name and the role of the '
      'operator', (tester) async {
    await openUsers(tester);

    await tester.tap(find.text('João Pereira'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.fill('Nome', 'João P. Pereira');
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    await tester.tapButton('Salvar');

    expect(find.text('Detalhe do operador'), findsOneWidget);
    expect(find.text('João P. Pereira'), findsOneWidget);
    expect(find.text('Administrador'), findsOneWidget);

    await goBack(tester);

    expect(find.text('João P. Pereira'), findsOneWidget);
    expect(find.text('Administrador'), findsNWidgets(2));
  });

  testWidgets('HU22 criterion 1: the confirmed reset shows the temporary '
      'password and goes back to the detail', (tester) async {
    await openUsers(tester);

    await tester.tap(find.text('João Pereira'));
    await tester.pumpAndSettle();
    await tester.tapButton('Redefinir senha');
    await tester.tap(find.text('Redefinir'));
    await tester.pumpAndSettle();

    expect(operators.changes, ['reset op-joao']);
    expect(find.text('Senha temporária'), findsOneWidget);
    expect(find.text('123123'), findsOneWidget);

    await tester.tapButton('Concluir');

    expect(find.text('Detalhe do operador'), findsOneWidget);
  });
}
