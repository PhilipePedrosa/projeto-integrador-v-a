import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/redemption_fakes.dart';
import '../support/sign_up_driver.dart';
import '../support/wallet_fakes.dart';

void main() {
  late FakePreferencesRepository preferences;
  late FakeRedemptionPermissions permissions;
  late FakeRedemptionRepository redemptions;
  late FakePresenceBeacon beacon;

  Future<void> openSaldo(
    WidgetTester tester, {
    bool tutorialSeen = false,
    PermissionState state = PermissionState.requestable,
  }) async {
    preferences = FakePreferencesRepository(tutorialSeen: tutorialSeen);
    permissions = FakeRedemptionPermissions(state: state);
    redemptions = FakeRedemptionRepository();
    beacon = FakePresenceBeacon();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          walletRepository: FakeWalletRepository(stored: sampleWallet),
          preferencesRepository: preferences,
          redemptionPermissions: permissions,
          redemptionRepository: redemptions,
          presenceBeacon: beacon,
          biometricAuthenticator: FakeBiometricAuthenticator(),
        ),
        CupertinoApp(theme: ConectaTheme.light(), home: const CustomerTabBar()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('HU28 criterion 1 and 2: the first redemption shows the '
      'tutorial and the explanation before the request of the system', (
    tester,
  ) async {
    await openSaldo(tester);

    await tester.tapButton('Resgatar pontos');
    expect(find.text('Resgate por proximidade'), findsOneWidget);

    await tester.tapButton('Pular');
    expect(find.text('Encontre o posto por perto'), findsOneWidget);
    expect(permissions.requests, 0);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Continuar'));
    await settle(tester);

    expect(permissions.requests, 1);
    expect(find.text('Aproxime-se do frentista'), findsOneWidget);
  });

  testWidgets('HU28 criterion 3: the permission denied for good shows the '
      'way to the settings', (tester) async {
    await openSaldo(
      tester,
      tutorialSeen: true,
      state: PermissionState.permanentlyDenied,
    );

    await tester.tapButton('Resgatar pontos');

    expect(find.text('Permita o Bluetooth'), findsOneWidget);
    expect(find.text('Abrir Ajustes'), findsOneWidget);
  });

  testWidgets('HU29 criterion 1: "Resgatar pontos" makes the device visible '
      'with the waves', (tester) async {
    await openSaldo(tester, tutorialSeen: true, state: PermissionState.granted);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Resgatar pontos'));
    await tester.pump();
    await settle(tester);

    expect(beacon.started, [samplePresence.token]);
    expect(find.text('Aproxime-se do frentista'), findsOneWidget);
  });

  testWidgets('HU29 criterion 2: leaving the screen stops the announcement '
      'and invalidates the identifier', (tester) async {
    await openSaldo(tester, tutorialSeen: true, state: PermissionState.granted);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Resgatar pontos'));
    await tester.pump();
    await settle(tester);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();

    expect(beacon.stopped, 1);
    expect(redemptions.withdrawn, 1);
    expect(find.text('Pontos disponíveis'), findsOneWidget);
  });

  Future<void> receiveRequest(WidgetTester tester) async {
    await openSaldo(tester, tutorialSeen: true, state: PermissionState.granted);
    await tester.tap(find.widgetWithText(CupertinoButton, 'Resgatar pontos'));
    await tester.pump();
    await settle(tester);
    redemptions.incoming.add('redemption-1');
    await settle(tester);
  }

  testWidgets('HU32 criterion 1: the customer confirms with the biometrics '
      'and sees the receipt', (tester) async {
    await receiveRequest(tester);

    expect(find.text('João P. solicitou um resgate'), findsOneWidget);

    await tester.tap(find.text('Confirmar com Face ID'));
    await settle(tester);

    expect(redemptions.confirmed, ['redemption-1']);
    expect(find.text('Nº 000412'), findsOneWidget);

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(find.text('Pontos disponíveis'), findsOneWidget);
    expect(redemptions.withdrawn, 1);
  });

  testWidgets('HU32 criterion 3: the refusal shows that the redemption was '
      'not completed', (tester) async {
    await receiveRequest(tester);

    await tester.tap(find.text('Recusar'));
    await settle(tester);

    expect(redemptions.refused, ['redemption-1']);
    expect(find.text('O cliente recusou o resgate.'), findsOneWidget);

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(find.text('Pontos disponíveis'), findsOneWidget);
  });
}
