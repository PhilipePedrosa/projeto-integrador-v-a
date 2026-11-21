import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/prepare_redemption.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_cubit.dart';
import 'package:conecta/features/redemption/presentation/redemption_preparation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/redemption_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakePreferencesRepository preferences;
  late FakeRedemptionPermissions permissions;
  late int ready;
  late int cancelled;

  Future<void> pumpFlow(
    WidgetTester tester, {
    bool tutorialSeen = false,
    PermissionState state = PermissionState.requestable,
    PermissionState answer = PermissionState.granted,
    CupertinoThemeData? theme,
  }) async {
    preferences = FakePreferencesRepository(tutorialSeen: tutorialSeen);
    permissions = FakeRedemptionPermissions(state: state, answer: answer);
    ready = 0;
    cancelled = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => PrepareRedemptionCubit(
            prepareRedemption: PrepareRedemption(preferences, permissions),
          )..load(),
          child: RedemptionPreparation(
            onReady: () => ready++,
            onCancel: () => cancelled++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the three pages of the tutorial in the first use (T23, '
      'HU28 criterion 1)', (tester) async {
    await pumpFlow(tester);

    expect(find.text('Resgate por proximidade'), findsOneWidget);

    await tester.tapButton('Continuar');
    expect(find.text('As duas telas abertas'), findsOneWidget);

    await tester.tapButton('Continuar');
    expect(find.text('Confirmação com biometria'), findsOneWidget);
    expect(preferences.tutorialSeen, isFalse);

    await tester.tapButton('Continuar');
    expect(preferences.tutorialSeen, isTrue);
    expect(find.text('Encontre o posto por perto'), findsOneWidget);
  });

  testWidgets('skips the rest of the tutorial', (tester) async {
    await pumpFlow(tester);

    await tester.tapButton('Pular');

    expect(preferences.tutorialSeen, isTrue);
    expect(find.text('Encontre o posto por perto'), findsOneWidget);
  });

  testWidgets('explains the Bluetooth before the request of the system (T24, '
      'HU28 criterion 2)', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await pumpFlow(tester, tutorialSeen: true);

    expect(
      find.text(
        'Para o resgate, o Conecta precisa usar o Bluetooth. O iPhone vai '
        'pedir a sua permissão em seguida.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Bluetooth, para achar os aparelhos por perto'),
      findsOneWidget,
    );
    expect(permissions.requests, 0);

    await tester.tapButton('Continuar');

    expect(permissions.requests, 1);
    expect(ready, 1);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('names the device of Android in the explanation', (tester) async {
    await pumpFlow(tester, tutorialSeen: true);

    expect(
      find.text(
        'Para o resgate, o Conecta precisa usar o Bluetooth. O aparelho vai '
        'pedir a sua permissão em seguida.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('leaves the redemption from "Agora não"', (tester) async {
    await pumpFlow(tester, tutorialSeen: true);

    await tester.tapButton('Agora não');

    expect(cancelled, 1);
    expect(permissions.requests, 0);
  });

  testWidgets('shows the denied permission with "Abrir Ajustes" (T49, HU28 '
      'criterion 3)', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await pumpFlow(
      tester,
      tutorialSeen: true,
      state: PermissionState.permanentlyDenied,
    );

    expect(find.text('Permita o Bluetooth'), findsOneWidget);
    expect(find.text('Abra os Ajustes do iPhone'), findsOneWidget);
    expect(find.text('Toque em Conecta'), findsOneWidget);
    expect(find.text('Ative o Bluetooth'), findsOneWidget);

    await tester.tapButton('Abrir Ajustes');

    expect(permissions.settingsOpened, 1);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('gives the steps of Android for the denied permission', (
    tester,
  ) async {
    await pumpFlow(
      tester,
      tutorialSeen: true,
      state: PermissionState.permanentlyDenied,
    );

    expect(find.text('Abra os Ajustes do aparelho'), findsOneWidget);
    expect(find.text('Toque em Permissões'), findsOneWidget);
    expect(find.text('Permita os Dispositivos próximos'), findsOneWidget);
  });

  testWidgets('goes on when the permission is granted in the settings', (
    tester,
  ) async {
    await pumpFlow(
      tester,
      tutorialSeen: true,
      state: PermissionState.permanentlyDenied,
    );

    permissions.state = PermissionState.granted;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(ready, 1);
  });

  testWidgets('closes the denied permission from "Fechar"', (tester) async {
    await pumpFlow(
      tester,
      tutorialSeen: true,
      state: PermissionState.permanentlyDenied,
    );

    await tester.tapButton('Fechar');

    expect(cancelled, 1);
  });

  testWidgets('goes straight on when everything is ready', (tester) async {
    await pumpFlow(tester, tutorialSeen: true, state: PermissionState.granted);

    expect(ready, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    for (final (screen, tutorialSeen, state) in [
      ('tutorial', false, PermissionState.requestable),
      ('permission request', true, PermissionState.requestable),
      ('denied permission', true, PermissionState.permanentlyDenied),
    ]) {
      testWidgets('in the $name theme, the $screen meets the contrast and '
          'tap target guidelines', (tester) async {
        final semantics = tester.ensureSemantics();

        await pumpFlow(
          tester,
          tutorialSeen: tutorialSeen,
          state: state,
          theme: theme,
        );

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  }
}
