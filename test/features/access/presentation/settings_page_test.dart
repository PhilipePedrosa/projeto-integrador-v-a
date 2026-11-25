import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/configure_biometrics.dart';
import 'package:conecta/features/access/domain/configure_settings.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/biometric_setting_cubit.dart';
import 'package:conecta/features/access/presentation/settings_cubit.dart';
import 'package:conecta/features/access/presentation/settings_page.dart';
import 'package:conecta/features/access/presentation/sign_out_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/list_tile_alignment.dart';
import '../../../support/text_color.dart';

void main() {
  late SettingsCubit settings;
  late FakeLinkOpener linkOpener;

  late FakePreferencesRepository preferences;
  late FakeCredentialVault vault;

  BiometricSettingCubit biometricSetting({BiometricKind? kind}) {
    vault = FakeCredentialVault(
      login: const StoredLogin(identifier: 'ana', password: '482915'),
    );

    return BiometricSettingCubit(
      configureBiometrics: ConfigureBiometrics(
        preferences,
        vault,
        FakeBiometricAuthenticator(kind: kind),
      ),
    );
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
    BiometricKind? kind,
    BiometricPreference biometrics = BiometricPreference.enabled,
  }) async {
    linkOpener = FakeLinkOpener();
    preferences = FakePreferencesRepository(biometrics: biometrics);
    settings = SettingsCubit(
      configureSettings: ConfigureSettings(preferences),
      linkOpener: linkOpener,
    );

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: settings),
            BlocProvider(create: (_) => biometricSetting(kind: kind)),
          ],
          child: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder check(String option) {
    return find.descendant(
      of: find.widgetWithText(CupertinoListTile, option),
      matching: find.byIcon(CupertinoIcons.check_mark),
    );
  }

  testWidgets('centers the title of each row (RNF02)', (tester) async {
    await pumpPage(tester);

    expectListTileTitlesCentered(tester);
  });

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

  group('biometrics (RF48)', () {
    CupertinoSwitch biometricSwitch(WidgetTester tester) {
      return tester.widget<CupertinoSwitch>(
        find.descendant(
          of: find.widgetWithText(CupertinoListTile, 'Entrar com Face ID'),
          matching: find.byType(CupertinoSwitch),
        ),
      );
    }

    testWidgets('shows the biometrics of the device and whether it is active', (
      tester,
    ) async {
      await pumpPage(tester, kind: BiometricKind.faceId);

      expect(biometricSwitch(tester).value, isTrue);
    });

    testWidgets('hides the biometrics on a device without it', (tester) async {
      await pumpPage(tester);

      expect(find.byType(CupertinoSwitch), findsNothing);
    });

    testWidgets('deactivates the biometrics and deletes the kept login '
        '(HU06 criterion 4)', (tester) async {
      await pumpPage(tester, kind: BiometricKind.faceId);

      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();

      expect(biometricSwitch(tester).value, isFalse);
      expect(preferences.biometrics, BiometricPreference.disabled);
      expect(vault.login, isNull);
    });

    testWidgets('activates the biometrics', (tester) async {
      await pumpPage(
        tester,
        kind: BiometricKind.faceId,
        biometrics: BiometricPreference.disabled,
      );

      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();

      expect(biometricSwitch(tester).value, isTrue);
      expect(preferences.biometrics, BiometricPreference.enabled);
    });
  });

  testWidgets('signs the operator out from "Sair", painted in red (T46, RF08, '
      'telas, principle 4)', (tester) async {
    final repository = FakeAuthRepository();
    var signedOut = 0;

    preferences = FakePreferencesRepository();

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
            BlocProvider(create: (_) => biometricSetting()),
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

    expect(
      textColorOf(tester, 'Sair'),
      ConectaTheme.errorColor.color.toARGB32(),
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
      await pumpPage(tester, theme: theme, kind: BiometricKind.faceId);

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
