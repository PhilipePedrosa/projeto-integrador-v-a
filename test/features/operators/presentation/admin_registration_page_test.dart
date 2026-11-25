import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/domain/register_operator.dart';
import 'package:conecta/features/operators/presentation/admin_registration_page.dart';
import 'package:conecta/features/operators/presentation/operator_registration_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';
import '../../../support/sign_up_driver.dart';
import '../../../support/text_color.dart';

void main() {
  late List<String> registered;
  late int signOutTaps;

  Future<void> pumpPage(
    WidgetTester tester, {
    Exception? failure,
    CupertinoThemeData? theme,
  }) async {
    registered = [];
    signOutTaps = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => OperatorRegistrationCubit(
            registerOperator: RegisterOperator(
              FakeOperatorRepository(failure: failure),
            ),
            role: Role.admin,
          ),
          child: AdminRegistrationPage(
            onRegistered: registered.add,
            onSignOut: () => signOutTaps++,
          ),
        ),
      ),
    );
  }

  Future<void> register(WidgetTester tester) async {
    await tester.fill('Usuário', 'ana');
    await tester.fill('Nome', 'Ana Lima');
    await tester.fill('CPF', '529.982.247-25');
    await tester.tapButton('Cadastrar');
  }

  testWidgets('shows the user name, the name, the CPF, "Cadastrar" and "Sair" '
      '(T47)', (tester) async {
    await pumpPage(tester);

    for (final label in ['Usuário', 'Nome', 'CPF']) {
      expect(find.widgetWithText(CupertinoTextFormFieldRow, label), findsOne);
    }

    expect(find.widgetWithText(CupertinoButton, 'Cadastrar'), findsOne);
    expect(find.widgetWithText(BarButton, 'Sair'), findsOne);
    expect(find.byType(CupertinoSlidingSegmentedControl<Role>), findsNothing);
  });

  testWidgets('reports the temporary password after the registration', (
    tester,
  ) async {
    await pumpPage(tester);

    await register(tester);

    expect(registered, ['123123']);
  });

  testWidgets('shows the error of the repeated field', (tester) async {
    await pumpPage(
      tester,
      failure: const DuplicatedOperatorField(OperatorField.cpf),
    );

    await register(tester);

    expect(find.text('Este CPF já pertence a outro operador.'), findsOneWidget);
  });

  testWidgets('signs out from "Sair", painted in red (telas, principle 4)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(
      textColorOf(tester, 'Sair'),
      ConectaTheme.errorColor.color.toARGB32(),
    );

    await tester.tapButton('Sair');

    expect(signOutTaps, 1);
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
        failure: const DuplicatedOperatorField(OperatorField.username),
      );

      await register(tester);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
