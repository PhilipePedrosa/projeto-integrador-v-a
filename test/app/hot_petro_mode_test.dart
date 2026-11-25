import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_page.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/catalog_fakes.dart';
import '../support/hot_petro_mode_fakes.dart';
import '../support/redemption_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  const joaoPaiva = RedemptionOperator(
    id: 'op-joao-paiva',
    username: 'joao.paulo',
    name: 'João Paiva',
  );

  late FakeAuthRepository auth;
  late FakeHotPetroModeRepository counter;
  late FakeRedemptionRepository redemptions;
  late FakePresenceScanner scanner;
  late FakeOperatorAccess access;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> enterMode(WidgetTester tester) async {
    auth = FakeAuthRepository();
    counter = FakeHotPetroModeRepository();
    redemptions = FakeRedemptionRepository();
    scanner = FakePresenceScanner();
    access = FakeOperatorAccess(operators: const [ana, joao, joaoPaiva]);

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          stationNetworkVerifier: FakeStationNetworkVerifier(
            const NetworkProof(nonce: 'nonce', signature: 'signature'),
          ),
          hotPetroModeRepository: counter,
          preferencesRepository: FakePreferencesRepository(tutorialSeen: true),
          redemptionPermissions: FakeRedemptionPermissions(
            state: PermissionState.granted,
          ),
          redemptionRepository: redemptions,
          presenceScanner: scanner,
          operatorAccess: access,
          catalogRepository: FakeCatalogRepository([], [
            product('Lavagem simples', '80'),
          ]),
        ),
        ConectaApp(
          initialRoute: Routes.signIn,
          initialTheme: await FakePreferencesRepository().theme(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo Hot Petro'));
    await tester.pumpAndSettle();
  }

  testWidgets('HU34 criterion 1: on the station network, the Hot Petro Mode '
      'shows the redemptions of the day, from the newest', (tester) async {
    await enterMode(tester);

    expect(find.byType(HotPetroModePage), findsOneWidget);
    expect(find.byType(GlassTabBar), findsNothing);
    expect(
      tester.getTopLeft(find.text('Ricardo A.')).dy,
      lessThan(tester.getTopLeft(find.text('Maria S.')).dy),
    );
  });

  testWidgets('HU34 criterion 2: a redemption completed on another device '
      'reaches the top of the list', (tester) async {
    await enterMode(tester);

    counter.complete(
      CounterRedemption(
        completedAt: DateTime(2026, 12, 1, 15, 5),
        customerName: 'Lucas F.',
        points: Decimal.fromInt(20),
        operatorName: 'Ana L.',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Lucas F.')).dy,
      lessThan(tester.getTopLeft(find.text('Ricardo A.')).dy),
    );
  });

  testWidgets('HU34 criterion 3: the operator chooses the own name, gives the '
      'password, and the session ends with the redemption', (tester) async {
    await enterMode(tester);

    await tester.tapButton('Resgatar pontos');

    expect(find.text('Continuar como'), findsNothing);

    await tester.tap(find.text('Ana L.'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '654321');
    await settle(tester);
    scanner.see(mariaToken, -60);
    await settle(tester);
    await tester.tap(find.text('Maria S.'));
    await tester.pumpAndSettle();
    redemptions.pairings.add(
      pairingWith(operatorId: ana.id, acknowledged: true),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);
    redemptions.outcomes.add(
      const RedemptionOutcome(status: RedemptionStatus.completed),
    );
    await settle(tester);
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(redemptions.requests.single.$1, 'token-of-ana.lima');
    expect(access.released, ['token-of-ana.lima']);
    expect(find.byType(HotPetroModePage), findsOneWidget);
  });

  testWidgets('HU34 criterion 4: two operators with the same abbreviation '
      'appear by the user name', (tester) async {
    await enterMode(tester);

    await tester.tapButton('Resgatar pontos');

    expect(find.text('joao.frentista'), findsOneWidget);
    expect(find.text('joao.paulo'), findsOneWidget);
    expect(find.text('Ana L.'), findsOneWidget);
  });

  testWidgets('the operator leaves the mode from "Sair do modo"', (
    tester,
  ) async {
    await enterMode(tester);

    await tester.tapButton('Sair do modo');

    expect(find.byType(SignInPage), findsOneWidget);
    expect(auth.events, contains('sign out'));
  });
}
