import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/hot_petro_mode/domain/watch_todays_redemptions.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_cubit.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/hot_petro_mode_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late int redemptions;
  late int leaves;

  Future<void> pumpPage(
    WidgetTester tester, {
    FakeHotPetroModeRepository? repository,
    CupertinoThemeData? theme,
  }) async {
    redemptions = 0;
    leaves = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => HotPetroModeCubit(
            watchTodaysRedemptions: WatchTodaysRedemptions(
              repository ?? FakeHotPetroModeRepository(),
            ),
          )..start(),
          child: HotPetroModePage(
            onRedeem: () => redemptions++,
            onLeave: () => leaves++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the hour, the customer, the points and the operator of '
      'each redemption of the day (T48, RF29)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Resgates de hoje'), findsOneWidget);
    expect(find.text('14h32'), findsOneWidget);
    expect(find.text('Ricardo A.'), findsOneWidget);
    expect(find.text('30,00 pts'), findsOneWidget);
    expect(find.text('Operador: Ana L.'), findsOneWidget);
    expect(find.text('9h10'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Ricardo A.')).dy,
      lessThan(tester.getTopLeft(find.text('Maria S.')).dy),
    );
  });

  testWidgets('tells that there are no redemptions today', (tester) async {
    await pumpPage(
      tester,
      repository: FakeHotPetroModeRepository(redemptions: []),
    );

    expect(find.text('Nenhum resgate hoje.'), findsOneWidget);
  });

  testWidgets('starts the redemption from "Resgatar pontos" (RF30)', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tapButton('Resgatar pontos');

    expect(redemptions, 1);
  });

  testWidgets('leaves the mode from "Sair do modo"', (tester) async {
    await pumpPage(tester);

    await tester.tapButton('Sair do modo');

    expect(leaves, 1);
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
