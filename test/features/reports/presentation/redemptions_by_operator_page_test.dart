import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/reports/domain/count_redemptions_by_operator.dart';
import 'package:conecta/features/reports/presentation/redemptions_by_operator_cubit.dart';
import 'package:conecta/features/reports/presentation/redemptions_by_operator_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/reports_fakes.dart';

void main() {
  Future<void> pumpPage(
    WidgetTester tester, {
    FakeReportsRepository? repository,
    CupertinoThemeData? theme,
  }) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => RedemptionsByOperatorCubit(
            countRedemptionsByOperator: CountRedemptionsByOperator(
              repository ?? FakeReportsRepository(),
            ),
            now: () => DateTime(2026, 12, 1, 19),
          )..load(),
          child: const RedemptionsByOperatorPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the period and each operator with the redemptions (T45, '
      'HU35 criterion 1)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Resgates por operador'), findsOneWidget);
    expect(find.text('De'), findsOneWidget);
    expect(find.text('Até'), findsOneWidget);
    expect(find.text('01/12/2026'), findsNWidgets(2));
    expect(find.text('João Pereira'), findsOneWidget);
    expect(find.text('12 resgates'), findsOneWidget);
    expect(find.text('1 resgate'), findsOneWidget);
  });

  testWidgets('tells that there are no operators in the period', (
    tester,
  ) async {
    await pumpPage(tester, repository: FakeReportsRepository(counts: []));

    expect(find.text('Nenhum operador no período.'), findsOneWidget);
  });

  testWidgets('opens the calendar of the start of the period', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('De'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoDatePicker), findsOneWidget);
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
