import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/catalog_fakes.dart';
import '../support/redemption_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeRedemptionRepository redemptions;
  late FakePresenceScanner scanner;
  late FakeOperatorAccess access;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> openHome(WidgetTester tester, Widget home, String userId) async {
    redemptions = FakeRedemptionRepository();
    scanner = FakePresenceScanner();
    access = FakeOperatorAccess();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: FakeAuthRepository(
            current: Session(userId: userId, role: Role.admin),
          ),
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
        CupertinoApp(theme: ConectaTheme.light(), home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pair(WidgetTester tester, String operatorId) async {
    redemptions.pairings.add(
      pairingWith(operatorId: operatorId, acknowledged: true),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> reachItems(WidgetTester tester) async {
    await tester.tapButton('Resgatar pontos');
    await tester.tap(find.text('Continuar como Ana Lima'));
    await settle(tester);

    expect(find.text('Operador: Ana Lima'), findsOneWidget);

    scanner.see(mariaToken, -60);
    await settle(tester);
    await tester.tap(find.text('Maria S.'));
    await tester.pumpAndSettle();
    await pair(tester, ana.id);
  }

  testWidgets('HU37 criterion 5: the operator sees the order of the customer, '
      'without changing it', (tester) async {
    await openHome(tester, const AdminTabBar(), ana.id);
    await reachItems(tester);

    expect(find.text('Pedido de Maria S.'), findsOneWidget);
    expect(find.text('Lavagem simples'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Mais 1')), findsNothing);
  });

  testWidgets('HU37 criterion 6: the order goes to the customer, and the app '
      'waits for the confirmation', (tester) async {
    await openHome(tester, const AdminTabBar(), ana.id);
    await reachItems(tester);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);

    expect(redemptions.requests.single.$2, mariaToken);
    expect(find.text('Aguardando o cliente'), findsOneWidget);
  });

  testWidgets('HU31 criterion 3: the operator cancels the pending redemption '
      'and sees that it was not completed', (tester) async {
    await openHome(tester, const AdminTabBar(), ana.id);
    await reachItems(tester);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);
    await tester.tap(find.text('Cancelar resgate'));
    await tester.pump();
    redemptions.outcomes.add(
      const RedemptionOutcome(
        status: RedemptionStatus.cancelled,
        reason: 'cancelled',
      ),
    );
    await tester.pumpAndSettle();

    expect(redemptions.cancelled.single.$2, 'redemption-1');
    expect(find.text('O operador cancelou o resgate.'), findsOneWidget);

    await tester.tapButton('Voltar ao início');

    expect(find.text('Gestão'), findsOneWidget);
  });

  testWidgets('T50: the operator goes back home when the server did not '
      'complete the order, which only the customer can change', (tester) async {
    await openHome(tester, const AdminTabBar(), ana.id);
    await reachItems(tester);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);
    redemptions.outcomes.add(
      const RedemptionOutcome(
        status: RedemptionStatus.notCompleted,
        reason: 'insufficient_points',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Voltar aos itens'), findsNothing);

    await tester.tapButton('Voltar ao início');

    expect(find.text('Gestão'), findsOneWidget);
  });

  testWidgets('HU32 criterion 1: the device of the operator shows the '
      'receipt once the customer confirms', (tester) async {
    await openHome(tester, const AdminTabBar(), ana.id);
    await reachItems(tester);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);
    redemptions.outcomes.add(
      const RedemptionOutcome(status: RedemptionStatus.completed),
    );
    await settle(tester);

    expect(find.text('Comprovante de resgate'), findsOneWidget);
    expect(find.text('Nº 000412'), findsOneWidget);

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(find.text('Gestão'), findsOneWidget);
  });

  testWidgets('HU32 criterion 3: the refusal reaches the operator', (
    tester,
  ) async {
    await openHome(tester, const AdminTabBar(), ana.id);
    await reachItems(tester);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);
    redemptions.outcomes.add(
      const RedemptionOutcome(
        status: RedemptionStatus.refused,
        reason: 'refused',
      ),
    );
    await settle(tester);

    expect(find.text('O cliente recusou o resgate.'), findsOneWidget);
  });

  testWidgets('RN39: the attendant sees the own redemptions of the day', (
    tester,
  ) async {
    await openHome(tester, const AttendantTabBar(), joao.id);

    expect(find.text('Meus resgates de hoje'), findsOneWidget);
    expect(find.text('Maria S.'), findsOneWidget);
  });

  testWidgets('RN39: the list of the day shows the redemption just '
      'completed', (tester) async {
    await openHome(tester, const AttendantTabBar(), joao.id);

    await tester.tapButton('Resgatar pontos');
    await tester.tap(find.text('Continuar como João Pereira'));
    await settle(tester);
    scanner.see(mariaToken, -60);
    await settle(tester);
    await tester.tap(find.text('Maria S.'));
    await tester.pumpAndSettle();
    await pair(tester, joao.id);
    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);
    redemptions
      ..todays = [
        OperatorRedemption(
          customerName: 'Pedro A.',
          total: Decimal.fromInt(80),
          items: 'Lavagem simples',
          completedAt: DateTime(2026, 11, 27, 15, 10),
        ),
        ...sampleTodays,
      ]
      ..outcomes.add(
        const RedemptionOutcome(status: RedemptionStatus.completed),
      );
    await settle(tester);
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(find.text('Pedro A.'), findsOneWidget);
    expect(find.text('3 resgates, 190,00 pontos no total.'), findsOneWidget);
  });

  testWidgets('HU33 criterion 2: the redemption of another operator goes in '
      'the name of that operator', (tester) async {
    await openHome(tester, const AdminTabBar(), ana.id);

    await tester.tapButton('Resgatar pontos');
    await tester.tap(find.text('Outro operador'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('João P.'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '654321');
    await settle(tester);

    expect(find.text('Operador: João Pereira'), findsOneWidget);

    scanner.see(mariaToken, -60);
    await settle(tester);
    await tester.tap(find.text('Maria S.'));
    await tester.pumpAndSettle();
    await pair(tester, joao.id);
    await tester.tap(find.widgetWithText(CupertinoButton, 'Enviar ao cliente'));
    await settle(tester);

    expect(redemptions.requests.single.$1, 'token-of-joao.frentista');

    redemptions.outcomes.add(
      const RedemptionOutcome(status: RedemptionStatus.completed),
    );
    await settle(tester);
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(access.released, ['token-of-joao.frentista']);
  });

  testWidgets('the attendant starts the redemption from Início (T26)', (
    tester,
  ) async {
    await openHome(tester, const AttendantTabBar(), joao.id);

    await tester.tapButton('Resgatar pontos');

    expect(find.text('Continuar como João Pereira'), findsOneWidget);
  });
}
