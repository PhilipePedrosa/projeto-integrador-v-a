import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/domain/manage_operators.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/domain/operator_errors.dart';
import 'package:conecta/features/operators/presentation/operator_detail_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_detail_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/operators_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeOperatorRepository repository;
  late List<Operator> edited;
  late List<String> passwords;

  Future<void> pumpPage(
    WidgetTester tester, {
    bool active = true,
    Exception? failure,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeOperatorRepository(failure: failure);
    edited = [];
    passwords = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => OperatorDetailCubit(
            manageOperators: ManageOperators(repository),
            operator: sampleOperator(active: active),
          ),
          child: OperatorDetailPage(
            onEdit: edited.add,
            onPasswordReset: passwords.add,
          ),
        ),
      ),
    );
  }

  testWidgets('shows the access and the profile of the operator (T36)', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('João Pereira'), findsOneWidget);
    expect(find.text('JP'), findsOneWidget);
    expect(find.text('Frentista'), findsOneWidget);
    expect(find.text('joao.frentista'), findsOneWidget);
    expect(find.text('Ativo'), findsOneWidget);
    expect(find.text('111.444.777-35'), findsOneWidget);
    expect(find.text('05/09/2026'), findsOneWidget);
    expect(
      find.text(
        'Um operador inativo não consegue entrar nem fazer resgates. '
        'O histórico dele é mantido.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('inactivates the operator after the confirmation '
      '(HU21 criterion 2)', (tester) async {
    await pumpPage(tester);

    await tester.tapButton('Inativar operador');

    expect(find.text('Inativar operador?'), findsOneWidget);

    await tester.tap(find.text('Inativar'));
    await tester.pumpAndSettle();

    expect(repository.changes, ['inactivate op-joao']);
    expect(find.text('Inativo'), findsOneWidget);
    expect(find.text('Reativar operador'), findsOneWidget);
  });

  testWidgets('keeps the operator active when the inactivation is canceled', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tapButton('Inativar operador');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(repository.changes, isEmpty);
    expect(find.text('Ativo'), findsOneWidget);
  });

  testWidgets('reactivates the operator after the confirmation '
      '(HU21 criterion 3)', (tester) async {
    await pumpPage(tester, active: false);

    await tester.tapButton('Reativar operador');

    expect(find.text('Reativar operador?'), findsOneWidget);

    await tester.tap(find.text('Reativar'));
    await tester.pumpAndSettle();

    expect(repository.changes, ['reactivate op-joao']);
    expect(find.text('Ativo'), findsOneWidget);
  });

  testWidgets('shows why the change was refused', (tester) async {
    await pumpPage(tester, failure: const OwnAccessUnchangeable());

    await tester.tapButton('Inativar operador');
    await tester.tap(find.text('Inativar'));
    await tester.pumpAndSettle();

    expect(find.text(OperatorDetailCubit.ownAccess), findsOneWidget);
  });

  testWidgets('resets the password after the confirmation and shows the '
      'temporary password (HU22 criterion 1, T52)', (tester) async {
    await pumpPage(tester);

    await tester.tapButton('Redefinir senha');

    expect(find.text('Redefinir senha?'), findsOneWidget);
    expect(
      find.text(
        'A senha do operador volta a ser 123123, e ele precisa trocá-la no '
        'próximo login. As sessões abertas dele são encerradas.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Redefinir'));
    await tester.pumpAndSettle();

    expect(repository.changes, ['reset op-joao']);
    expect(passwords, ['123123']);
  });

  testWidgets('keeps the password when the reset is canceled (RN64)', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tapButton('Redefinir senha');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(repository.changes, isEmpty);
    expect(passwords, isEmpty);
  });

  testWidgets('opens the edition from "Editar"', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Editar'));

    expect(edited.single.id, 'op-joao');
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    for (final active in [true, false]) {
      testWidgets('in the $name theme, the page of an '
          '${active ? 'active' : 'inactive'} operator meets the contrast '
          'and tap target guidelines', (tester) async {
        final semantics = tester.ensureSemantics();

        await pumpPage(tester, active: active, theme: theme);

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  }
}
