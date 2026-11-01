import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/presentation/users_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/operators_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeOperatorRepository operators;

  Future<void> registerOperator(WidgetTester tester) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(operatorRepository: operators),
        const CupertinoApp(home: AdminTabBar()),
      ),
    );
    await tester.tap(find.text('Usuários').last);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Adicionar operador'));
    await tester.pumpAndSettle();
    await tester.fill('Usuário', 'bruno');
    await tester.fill('Nome', 'Bruno Reis');
    await tester.fill('CPF', '529.982.247-25');
    await tester.tapButton('Cadastrar');
  }

  testWidgets('HU20 criterion 1: with a new user name and CPF, the app shows '
      'the temporary password 123123', (tester) async {
    operators = FakeOperatorRepository();

    await registerOperator(tester);

    expect(operators.created.single.role, Role.attendant);
    expect(find.text('123123'), findsOneWidget);

    await tester.tapButton('Concluir');

    expect(find.byType(UsersPage), findsOneWidget);
  });

  testWidgets('HU20 criterion 2: with the CPF of another operator, the app '
      'points the repeated field', (tester) async {
    operators = FakeOperatorRepository(
      failure: const DuplicatedOperatorField(OperatorField.cpf),
    );

    await registerOperator(tester);

    expect(find.text('Este CPF já pertence a outro operador.'), findsOneWidget);
    expect(find.text('123123'), findsNothing);
  });
}
