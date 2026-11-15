import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/presentation/users_cubit.dart';
import 'package:conecta/features/operators/presentation/users_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';

void main() {
  late int adds;
  late List<Operator> opened;

  Future<void> pumpPage(
    WidgetTester tester, {
    FakeOperatorRepository? repository,
    CupertinoThemeData? theme,
  }) async {
    adds = 0;
    opened = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => UsersCubit(
            manageOperators: ManageOperators(
              repository ?? FakeOperatorRepository(),
            ),
          )..load(),
          child: UsersPage(onAdd: () => adds++, onOpen: opened.add),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('adds an operator from "+" in the navigation bar (T33)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Usuários'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Adicionar operador'));

    expect(adds, 1);
  });

  testWidgets('lists the active operators with the initials, the user name '
      'and the role (T33)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Ana Lima'), findsOneWidget);
    expect(find.text('AL'), findsOneWidget);
    expect(find.text('ana.lima'), findsOneWidget);
    expect(find.text('Administrador'), findsOneWidget);
    expect(find.text('João Pereira'), findsOneWidget);
    expect(find.text('JP'), findsOneWidget);
    expect(find.text('Frentista'), findsNWidgets(2));
    expect(find.text('Carlos Mendes'), findsNothing);
  });

  testWidgets('warns that the temporary password was not changed yet', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Senha temporária ainda não trocada'), findsOneWidget);
    expect(find.text('rafael.d'), findsNothing);
  });

  testWidgets('shows only the inactive operators in "Inativos" '
      '(HU21 criterion 1)', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Inativos'));
    await tester.pumpAndSettle();

    expect(find.text('Carlos Mendes'), findsOneWidget);
    expect(find.text('Ana Lima'), findsNothing);
    expect(find.text('João Pereira'), findsNothing);

    await tester.tap(find.text('Ativos'));
    await tester.pumpAndSettle();

    expect(find.text('Carlos Mendes'), findsNothing);
    expect(find.text('Ana Lima'), findsOneWidget);
  });

  testWidgets('says when there is no operator in the situation', (
    tester,
  ) async {
    await pumpPage(
      tester,
      repository: FakeOperatorRepository(operators: [sampleOperator()]),
    );

    await tester.tap(find.text('Inativos'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum operador inativo.'), findsOneWidget);
  });

  testWidgets('opens the operator touched', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('João Pereira'));

    expect(opened.single.id, 'op-joao');
  });

  testWidgets('shows the failure to load', (tester) async {
    await pumpPage(
      tester,
      repository: FakeOperatorRepository(listFailure: Exception('offline')),
    );

    expect(find.text(UsersCubit.loadFailed), findsOneWidget);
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
