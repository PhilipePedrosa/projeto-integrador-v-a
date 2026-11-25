import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/presentation/store_page.dart';
import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/access_fakes.dart';
import '../test/support/app_dependencies.dart';
import '../test/support/catalog_fakes.dart';
import '../test/support/operators_fakes.dart';
import '../test/support/redemption_fakes.dart';
import '../test/support/sales_import_fakes.dart';
import '../test/support/sign_up_driver.dart';
import '../test/support/wallet_fakes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('an administrator sees the pending import and inactivates an '
      'operator (HU27 and HU21)', (tester) async {
    final reminder = FakeImportReminder();
    final operators = FakeOperatorRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          importReminder: reminder,
          operatorRepository: operators,
        ),
        CupertinoApp(theme: ConectaTheme.light(), home: const AdminTabBar()),
      ),
    );
    await tester.pumpAndSettle();

    expect(reminder.shown, [ImportWeek.before(DateTime.now())]);
    expect(find.text('Importação pendente'), findsOneWidget);

    await tester.tap(find.text('Usuários').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('João Pereira'));
    await tester.pumpAndSettle();
    await tester.tapButton('Inativar operador');
    await tester.tap(find.text('Inativar'));
    await tester.pumpAndSettle();

    expect(operators.changes, ['inactivate op-joao']);
  });

  testWidgets('a customer learns the redemption, becomes visible and '
      'confirms it with the biometrics (HU28, HU29 and HU32)', (tester) async {
    final permissions = FakeRedemptionPermissions(
      state: PermissionState.requestable,
    );
    final redemptions = FakeRedemptionRepository();
    final beacon = FakePresenceBeacon();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          walletRepository: FakeWalletRepository(stored: sampleWallet),
          preferencesRepository: FakePreferencesRepository(),
          redemptionPermissions: permissions,
          redemptionRepository: redemptions,
          presenceBeacon: beacon,
          biometricAuthenticator: FakeBiometricAuthenticator(),
          catalogRepository: FakeCatalogRepository([], [
            product('Lavagem simples', '80'),
          ]),
        ),
        CupertinoApp(theme: ConectaTheme.light(), home: const CustomerTabBar()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapButton('Resgatar pontos');
    await tester.ensureVisible(find.text('Lavagem simples'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lavagem simples'));
    await tester.pumpAndSettle();
    await tester.tapButton('Adicionar ao pedido');
    await tester.tapButton('Resgatar pontos');
    await tester.tapButton('Pular');
    await tester.tap(find.widgetWithText(CupertinoButton, 'Continuar'));
    await settle(tester);

    expect(permissions.requests, 1);
    expect(beacon.started, [samplePresence.token]);

    redemptions.pairings.add(pairingWith());
    await settle(tester);

    expect(find.text('João P. está conferindo o seu pedido'), findsOneWidget);
    expect(redemptions.acknowledgedPairings, greaterThan(0));

    redemptions.incoming.add('redemption-1');
    await settle(tester);
    await tester.tap(find.text('Confirmar com Face ID'));
    await settle(tester);

    expect(redemptions.confirmed, ['redemption-1']);
    expect(find.text('Nº 000412'), findsOneWidget);

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(redemptions.withdrawn, 1);
    expect(find.byType(StorePage), findsOneWidget);
  });

  testWidgets('an attendant finds the customer, sends the items and sees '
      'the redemption in the list of the day (HU33, HU30, HU31, HU32 and '
      'RN39)', (tester) async {
    final redemptions = FakeRedemptionRepository();
    final scanner = FakePresenceScanner();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: FakeAuthRepository(
            current: Session(userId: joao.id, role: Role.attendant),
          ),
          preferencesRepository: FakePreferencesRepository(tutorialSeen: true),
          redemptionPermissions: FakeRedemptionPermissions(
            state: PermissionState.granted,
          ),
          redemptionRepository: redemptions,
          presenceScanner: scanner,
          operatorAccess: FakeOperatorAccess(),
          catalogRepository: FakeCatalogRepository([], [
            product('Lavagem simples', '80'),
          ]),
        ),
        CupertinoApp(
          theme: ConectaTheme.light(),
          home: const AttendantTabBar(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapButton('Resgatar pontos');
    await tester.tap(find.text('Continuar como João Pereira'));
    await settle(tester);
    scanner.see(mariaToken, -60);
    await settle(tester);
    await tester.tap(find.text('Maria S.'));
    await tester.pumpAndSettle();
    redemptions.pairings.add(
      pairingWith(operatorId: joao.id, acknowledged: true),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);

    expect(redemptions.requests.single.$2, mariaToken);

    redemptions
      ..todays = [
        OperatorRedemption(
          customerName: 'Pedro A.',
          total: Decimal.fromInt(80),
          items: 'Lavagem simples',
          completedAt: DateTime(2026, 11, 27, 15, 10),
        ),
      ]
      ..outcomes.add(
        const RedemptionOutcome(status: RedemptionStatus.completed),
      );
    await settle(tester);

    expect(find.text('Comprovante de resgate'), findsOneWidget);

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(find.text('Pedro A.'), findsOneWidget);
    expect(find.text('1 resgate, 80,00 pontos no total.'), findsOneWidget);
  });
}
