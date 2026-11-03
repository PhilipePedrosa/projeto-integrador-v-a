import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_registration_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeOperatorRepository repository;
  late List<String> registered;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? failure,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeOperatorRepository(failure: failure);
    registered = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => OperatorRegistrationCubit(
            registerOperator: RegisterOperator(repository),
            role: Role.attendant,
          ),
          child: OperatorRegistrationPage(onRegistered: registered.add),
        ),
      ),
    );
  }

  Future<void> register(WidgetTester tester) async {
    await tester.fill('Usuário', 'bruno');
    await tester.fill('Nome', 'Bruno Reis');
    await tester.fill('CPF', '529.982.247-25');
    await tester.tapButton('Cadastrar');
  }

  testWidgets('asks for the user name, the name, the CPF and the role (T34)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Novo operador'), findsOneWidget);

    for (final label in ['Usuário', 'Nome', 'CPF']) {
      expect(find.widgetWithText(CupertinoTextFormFieldRow, label), findsOne);
    }

    expect(find.text('Frentista'), findsOneWidget);
    expect(find.text('Administrador'), findsOneWidget);
  });

  testWidgets('registers the chosen role and reports the temporary password', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    await register(tester);

    expect(repository.created.single.role, Role.admin);
    expect(registered, ['123123']);
  });

  testWidgets('points the repeated user name (HU20 criterion 2)', (
    tester,
  ) async {
    await pumpPage(
      tester,
      failure: const DuplicatedOperatorField(OperatorField.username),
    );

    await register(tester);

    expect(
      find.text('Este nome de usuário já pertence a outro operador.'),
      findsOneWidget,
    );
    expect(registered, isEmpty);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(
        tester,
        theme: theme,
        failure: const DuplicatedOperatorField(OperatorField.cpf),
      );

      await register(tester);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
