import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/sign_up_driver.dart';

void main() {
  const proof = NetworkProof(nonce: 'nonce', signature: 'signature');

  Future<void> openSignIn(
    WidgetTester tester, {
    required FakeAuthRepository auth,
    NetworkProof? withProof,
    FakeCredentialVault? vault,
  }) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          stationNetworkVerifier: FakeStationNetworkVerifier(withProof),
          credentialVault: vault,
        ),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> signInAsOperator(WidgetTester tester) async {
    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();
    await tester.tapButton('Entrar como operador');
    await tester.fill('Usuário', 'ana');
    await tester.fill('Senha', '482915');
    await tester.tapButton('Entrar');
  }

  testWidgets('HU03 criterion 1: the attendant on the station network signs in '
      'and the app opens the attendant Início', (tester) async {
    final auth = FakeAuthRepository(role: Role.attendant);
    await openSignIn(tester, auth: auth, withProof: proof);

    await signInAsOperator(tester);

    expect(auth.proofs, [same(proof)]);
    expect(find.byType(AttendantTabBar), findsOneWidget);
    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      0,
    );
  });

  testWidgets('HU03 criterion 2: outside the station network, the server '
      'refuses the attendant and the app shows the warning', (tester) async {
    final vault = FakeCredentialVault(stored: 'credential');
    await openSignIn(
      tester,
      auth: FakeAuthRepository(failure: const OutsideStationNetwork()),
      vault: vault,
    );

    await signInAsOperator(tester);

    expect(
      find.text('O login precisa ser feito na rede do posto.'),
      findsOneWidget,
    );
    expect(find.byType(AttendantTabBar), findsNothing);
    expect(vault.stored, isNull);
  });

  testWidgets('HU03 criterion 3: an administrator validated on the station '
      'network signs in outside it within 7 days', (tester) async {
    final auth = FakeAuthRepository(role: Role.admin);
    await openSignIn(
      tester,
      auth: auth,
      vault: FakeCredentialVault(stored: 'credential'),
    );

    expect(find.byType(CupertinoSlidingSegmentedControl<AccessMode>), findsOne);

    await signInAsOperator(tester);

    expect(auth.proofs, [null]);
    expect(auth.credentials, ['credential']);
    expect(find.byType(AdminTabBar), findsOneWidget);
  });

  testWidgets('HU03 criterion 4: after 7 days without the station network, the '
      'server refuses the administrator outside it', (tester) async {
    final vault = FakeCredentialVault(stored: 'expired-credential');
    await openSignIn(
      tester,
      auth: FakeAuthRepository(failure: const OutsideStationNetwork()),
      vault: vault,
    );

    await signInAsOperator(tester);

    expect(
      find.text('O login precisa ser feito na rede do posto.'),
      findsOneWidget,
    );
    expect(find.byType(AdminTabBar), findsNothing);
    expect(vault.stored, isNull);
  });

  testWidgets('HU03 criterion 5: an inactive operator is refused', (
    tester,
  ) async {
    await openSignIn(
      tester,
      auth: FakeAuthRepository(failure: const InvalidCredentials()),
      withProof: proof,
    );

    await signInAsOperator(tester);

    expect(find.text('Usuário ou senha incorretos.'), findsOneWidget);
    expect(find.byType(AttendantTabBar), findsNothing);
  });

  testWidgets('the administrator validated on the station network keeps the '
      'device credential', (tester) async {
    final vault = FakeCredentialVault();
    await openSignIn(
      tester,
      auth: FakeAuthRepository(
        role: Role.admin,
        issuedCredential: 'new-credential',
      ),
      withProof: proof,
      vault: vault,
    );

    await signInAsOperator(tester);

    expect(vault.stored, 'new-credential');
  });

  testWidgets('the operator signs out in Ajustes and goes back to the sign-in, '
      'ending the device validation (RF08, RN19B)', (tester) async {
    final auth = FakeAuthRepository(role: Role.admin);
    await openSignIn(tester, auth: auth, withProof: proof);
    await signInAsOperator(tester);

    await tester.tap(find.text('Ajustes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoButton, 'Sair'));
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);
    expect(auth.events, ['sign out', 'delete credential', 'clear cache']);
  });

  test('each role opens on its own home', () {
    final routes = {
      Role.customer: Routes.customerHome,
      Role.admin: Routes.adminHome,
      Role.attendant: Routes.attendantHome,
      Role.system: Routes.systemHome,
      Role.station: Routes.hotPetroMode,
    };

    expect({for (final role in Role.values) role: homeRoute(role)}, routes);
  });
}
