import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/access_fakes.dart';
import '../test/support/app_dependencies.dart';
import '../test/support/sign_up_driver.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openApp(
    WidgetTester tester, {
    FakeStationNetworkVerifier? stationNetworkVerifier,
  }) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(stationNetworkVerifier: stationNetworkVerifier),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a new customer creates the account from the sign-in and '
      'lands on Saldo (HU08)', (tester) async {
    await openApp(tester);

    await tester.tapButton('Criar conta');
    await tester.fillUntilPassword();
    await tester.tap(find.text('Li e aceito os termos'));
    await tester.pump();
    await tester.tapButton('Criar conta');

    expect(find.byType(CustomerTabBar), findsOneWidget);
  });

  testWidgets('a customer signs in, chooses the dark theme and signs out '
      '(HU01 and HU07)', (tester) async {
    await openApp(tester);

    await tester.fill('CPF ou CNPJ', '529.982.247-25');
    await tester.fill('Senha', '482915');
    await tester.tapButton('Entrar');
    await openTab(tester, 'Ajustes');
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();

    expect(
      CupertinoTheme.of(tester.element(find.byType(CustomerTabBar)))
          .primaryColor,
      BrandColors.darkAccentGreen,
    );

    await openTab(tester, 'Perfil');
    await tester.tap(find.widgetWithText(CupertinoButton, 'Sair'));
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('the "Cliente / Operador" control appears on the station '
      'network (HU02)', (tester) async {
    await openApp(
      tester,
      stationNetworkVerifier: FakeStationNetworkVerifier(
        const NetworkProof(nonce: 'nonce', signature: 'signature'),
      ),
    );

    expect(
      find.byType(CupertinoSlidingSegmentedControl<AccessMode>),
      findsOneWidget,
    );
  });
}
