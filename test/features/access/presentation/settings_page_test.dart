import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/configure_settings.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/access/presentation/settings_cubit.dart';
import 'package:conecta/features/access/presentation/settings_page.dart';
import 'package:conecta/features/access/presentation/sign_out_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late SettingsCubit settings;
  late FakeLinkOpener linkOpener;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    linkOpener = FakeLinkOpener();
    settings = SettingsCubit(
      configureSettings: ConfigureSettings(FakePreferencesRepository()),
      linkOpener: linkOpener,
    );

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider.value(value: settings, child: const SettingsPage()),
      ),
    );
  }

  Finder check(String option) {
    return find.descendant(
      of: find.widgetWithText(CupertinoListTile, option),
      matching: find.byIcon(CupertinoIcons.check_mark),
    );
  }

  testWidgets('offers the automatic, light and dark themes, with the '
      'automatic one chosen (RF47)', (tester) async {
    await pumpPage(tester);

    expect(check('Automático'), findsOneWidget);
    expect(check('Claro'), findsNothing);
    expect(check('Escuro'), findsNothing);
  });

  testWidgets('chooses the dark theme', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Escuro'));
    await tester.pump();

    expect(settings.state, AppTheme.dark);
    expect(check('Escuro'), findsOneWidget);
    expect(check('Automático'), findsNothing);
  });

  testWidgets('warns before opening the developer link and opens it only '
      'after "Abrir" (criterion 3, T51)', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Desenvolvido por Philipe Pedrosa'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(linkOpener.opened, isEmpty);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(linkOpener.opened, [Uri.parse('https://github.com/philipepedrosa')]);
  });

  testWidgets('does not open the developer link after "Cancelar"', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Desenvolvido por Philipe Pedrosa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(linkOpener.opened, isEmpty);
  });

  testWidgets('does not offer "Sair" to the customer, who signs out in '
      'Perfil', (tester) async {
    await pumpPage(tester);

    expect(find.widgetWithText(CupertinoButton, 'Sair'), findsNothing);
  });

  testWidgets('signs the operator out from "Sair" (T46, RF08)', (tester) async {
    final repository = FakeAuthRepository();
    var signedOut = 0;

    await tester.pumpWidget(
      CupertinoApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => SettingsCubit(
                configureSettings: ConfigureSettings(
                  FakePreferencesRepository(),
                ),
                linkOpener: FakeLinkOpener(),
              ),
            ),
            BlocProvider(
              create: (_) => SignOutCubit(
                signOut: SignOut(
                  repository,
                  FakeCredentialVault(events: repository.events),
                  FakeLocalCache(repository.events),
                ),
              ),
            ),
          ],
          child: SettingsPage(onSignedOut: () => signedOut++),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(CupertinoButton, 'Sair'));
    await tester.pumpAndSettle();

    expect(repository.events, ['sign out', 'delete credential', 'clear cache']);
    expect(signedOut, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page and the warning meet the '
        'contrast and tap target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.tap(find.text('Desenvolvido por Philipe Pedrosa'));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
