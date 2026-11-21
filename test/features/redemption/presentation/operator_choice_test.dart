import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/choose_redemption_operator.dart';
import 'package:conecta/features/redemption/presentation/choose_operator_cubit.dart';
import 'package:conecta/features/redemption/presentation/operator_choice_sheet.dart';
import 'package:conecta/features/redemption/presentation/select_operator_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  group('T27', () {
    late List<String> actions;

    Future<void> pumpSheet(
      WidgetTester tester, {
      CupertinoThemeData? theme,
    }) async {
      actions = [];

      await tester.pumpWidget(
        CupertinoApp(
          theme: theme ?? ConectaTheme.light(),
          home: CupertinoPageScaffold(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: OperatorChoiceSheet(
                currentName: 'Ana Lima',
                onContinue: () => actions.add('continue'),
                onOther: () => actions.add('other'),
                onCancel: () => actions.add('cancel'),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('asks who makes the redemption (HU33 criterion 1)', (
      tester,
    ) async {
      await pumpSheet(tester);

      expect(find.text('Quem está fazendo o resgate?'), findsOneWidget);
      expect(
        find.text('O resgate fica em nome do operador escolhido.'),
        findsOneWidget,
      );
      expect(find.text('AL'), findsOneWidget);
      expect(find.text('Usuário conectado'), findsOneWidget);

      await tester.tap(find.text('Continuar como Ana Lima'));
      await tester.tap(find.text('Outro operador'));
      await tester.tapButton('Cancelar');

      expect(actions, ['continue', 'other', 'cancel']);
    });

    for (final (name, theme) in [
      ('light', ConectaTheme.light()),
      ('dark', ConectaTheme.dark()),
    ]) {
      testWidgets('in the $name theme, the sheet meets the contrast and tap '
          'target guidelines', (tester) async {
        final semantics = tester.ensureSemantics();

        await pumpSheet(tester, theme: theme);

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  });

  group('T28', () {
    late FakeOperatorAccess access;
    late List<String> chosen;
    late int cancelled;

    Future<void> pumpPage(
      WidgetTester tester, {
      CupertinoThemeData? theme,
    }) async {
      access = FakeOperatorAccess();
      chosen = [];
      cancelled = 0;

      await tester.pumpWidget(
        CupertinoApp(
          theme: theme ?? ConectaTheme.light(),
          home: BlocProvider(
            create: (_) => ChooseOperatorCubit(
              chooseRedemptionOperator: ChooseRedemptionOperator(access),
              currentUserId: ana.id,
            )..load(),
            child: SelectOperatorPage(
              onChosen: (operator) => chosen.add(operator.accessToken!),
              onCancel: () => cancelled++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the active operators in a grid, with the user name '
        'when the abbreviation repeats (T28, RN24)', (tester) async {
      await pumpPage(tester);

      expect(find.text('Quem é você?'), findsOneWidget);
      expect(find.text('Ana L.'), findsOneWidget);
      expect(find.text('João P.'), findsOneWidget);
      expect(find.text('rafael.dias'), findsOneWidget);
      expect(find.text('rafael.duarte'), findsOneWidget);
      expect(find.text('JP'), findsOneWidget);
    });

    testWidgets('records the other operator after the own password '
        '(HU33 criterion 2)', (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text('João P.'));
      await tester.pumpAndSettle();

      expect(find.text('Senha de João Pereira'), findsOneWidget);

      await tester.enterText(find.byType(CupertinoTextField), '654321');
      await tester.pumpAndSettle();

      expect(chosen, ['token-of-joao.frentista']);
    });

    testWidgets('tells the wrong password', (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text('João P.'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), '111111');
      await tester.pumpAndSettle();

      expect(find.text(ChooseOperatorCubit.wrongPassword), findsOneWidget);
      expect(chosen, isEmpty);
    });

    testWidgets('leaves from "Cancelar"', (tester) async {
      await pumpPage(tester);

      await tester.tap(find.text('Cancelar'));

      expect(cancelled, 1);
    });

    for (final (name, theme) in [
      ('light', ConectaTheme.light()),
      ('dark', ConectaTheme.dark()),
    ]) {
      testWidgets('in the $name theme, the page meets the contrast and tap '
          'target guidelines', (tester) async {
        final semantics = tester.ensureSemantics();

        await pumpPage(tester, theme: theme);
        await tester.tap(find.text('João P.'));
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  });
}
