import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/presentation/operator_edit_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_edit_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeOperatorRepository repository;
  late List<Operator> saved;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    repository = FakeOperatorRepository();
    saved = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => OperatorEditCubit(
            manageOperators: ManageOperators(repository),
            operator: sampleOperator(),
          ),
          child: OperatorEditPage(onSaved: saved.add),
        ),
      ),
    );
  }

  testWidgets('changes the name and the role of the operator (T36)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('Editar operador'), findsOneWidget);
    expect(find.text('João Pereira'), findsOneWidget);

    await tester.fill('Nome', 'João P. Pereira');
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    await tester.tapButton('Salvar');

    expect(repository.changes, ['update op-joao João P. Pereira admin']);
    expect(saved.single.name, 'João P. Pereira');
    expect(saved.single.role, Role.admin);
  });

  testWidgets('shows the error below the name', (tester) async {
    await pumpPage(tester);

    await tester.fill('Nome', ' ');
    await tester.tapButton('Salvar');

    expect(find.text(OperatorEditCubit.missingName), findsOneWidget);
    expect(saved, isEmpty);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpPage(tester, theme: theme);
      await tester.fill('Nome', ' ');
      await tester.tapButton('Salvar');

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
