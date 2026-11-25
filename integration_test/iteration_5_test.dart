import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_page.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/access_fakes.dart';
import '../test/support/app_dependencies.dart';
import '../test/support/catalog_fakes.dart';
import '../test/support/customer_account_fakes.dart';
import '../test/support/hot_petro_mode_fakes.dart';
import '../test/support/operators_fakes.dart';
import '../test/support/redemption_fakes.dart';
import '../test/support/reports_fakes.dart';
import '../test/support/sign_up_driver.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('a customer edits the phone, turns on the promotions and '
      'deletes the account (HU10, HU11 and HU12)', (tester) async {
    final customers = FakeCustomerRepository();
    final profiles = FakeProfileRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          customerRepository: customers,
          profileRepository: profiles,
        ),
        const ConectaApp(initialRoute: Routes.customerHome),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.fill('Telefone', '62988887777');
    await tester.tapButton('Salvar');

    expect(find.text('(62) 98888-7777'), findsOneWidget);

    await tester.ensureVisible(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();

    expect(customers.consentChanges, [true]);

    await tester.tapButton('Excluir conta');
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(customers.deleted, 1);
    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('an administrator resets a password, counts the redemptions '
      'and generates the movement report (HU22, HU35 and HU36)', (
    tester,
  ) async {
    final operators = FakeOperatorRepository();
    final reports = FakeReportsRepository();
    final sharer = FakeReportSharer();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          operatorRepository: operators,
          reportsRepository: reports,
          reportSharer: sharer,
        ),
        CupertinoApp(theme: ConectaTheme.light(), home: const AdminTabBar()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resgates por operador'));
    await tester.pumpAndSettle();

    expect(find.text('12 resgates'), findsOneWidget);

    await tester.tap(find.byType(ConectaBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Relatório de movimentação'));
    await tester.pumpAndSettle();
    await tester.tapButton('Gerar relatório');

    expect(sharer.files.single.mimeType, 'application/pdf');

    await tester.tap(find.byType(ConectaBackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usuários').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('João Pereira'));
    await tester.pumpAndSettle();
    await tester.tapButton('Redefinir senha');
    await tester.tap(find.text('Redefinir'));
    await tester.pumpAndSettle();

    expect(operators.changes, ['reset op-joao']);
    expect(find.text('123123'), findsOneWidget);
  });

  testWidgets('the Hot Petro Mode shows the day and an operator redeems with '
      'the own password (HU34)', (tester) async {
    final redemptions = FakeRedemptionRepository();
    final scanner = FakePresenceScanner();
    final access = FakeOperatorAccess();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          stationNetworkVerifier: FakeStationNetworkVerifier(
            const NetworkProof(nonce: 'nonce', signature: 'signature'),
          ),
          hotPetroModeRepository: FakeHotPetroModeRepository(),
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
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo Hot Petro'));
    await tester.pumpAndSettle();

    expect(find.byType(HotPetroModePage), findsOneWidget);
    expect(find.text('Ricardo A.'), findsOneWidget);

    await tester.tapButton('Resgatar pontos');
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

    expect(access.released, ['token-of-ana.lima']);
    expect(find.byType(HotPetroModePage), findsOneWidget);
  });
}
