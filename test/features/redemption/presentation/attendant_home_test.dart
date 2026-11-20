import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/list_my_redemptions.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_cubit.dart';
import 'package:conecta/features/redemption/presentation/attendant_home_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/redemption_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeRedemptionRepository repository;
  late int redemptions;

  Future<void> pumpPage(
    WidgetTester tester, {
    bool empty = false,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeRedemptionRepository();
    if (empty) {
      repository.todays = [];
    }
    redemptions = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => AttendantHomeCubit(
            listMyRedemptions: ListMyRedemptions(repository),
          )..load(),
          child: AttendantHomePage(onRedeem: () => redemptions++),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists the own redemptions of the day with the hour, the '
      'customer, the items and the points (T26, RN39)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Meus resgates de hoje'), findsOneWidget);
    expect(find.text('14h32'), findsOneWidget);
    expect(find.text('Maria S.'), findsOneWidget);
    expect(
      find.text('Lavagem simples, Desconto de R\$ 20,00, gasolina comum'),
      findsOneWidget,
    );
    expect(find.text('80,00'), findsOneWidget);
    expect(find.text('8h47'), findsOneWidget);
    expect(find.text('2 resgates, 110,00 pontos no total.'), findsOneWidget);
  });

  testWidgets('says when there is no redemption today', (tester) async {
    await pumpPage(tester, empty: true);

    expect(find.text('Nenhum resgate hoje.'), findsOneWidget);
  });

  testWidgets('starts the redemption (T26)', (tester) async {
    await pumpPage(tester);

    await tester.tapButton('Resgatar pontos');

    expect(redemptions, 1);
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
