import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/access/presentation/sign_in_page.dart';
import 'package:conecta/features/operators/presentation/admin_registration_page.dart';
import 'package:conecta/features/operators/presentation/temporary_password_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/operators_fakes.dart';
import '../support/sign_up_driver.dart';

void main() {
  const proof = NetworkProof(nonce: 'nonce', signature: 'signature');

  Future<void> signInAsSystem(
    WidgetTester tester, {
    required FakeAuthRepository auth,
    FakeOperatorRepository? operators,
  }) async {
    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          stationNetworkVerifier: FakeStationNetworkVerifier(proof),
          operatorRepository: operators,
        ),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();
    await tester.tapButton('Entrar como operador');
    await tester.fill('Senha', '241020261907');
    await tester.tapButton('Entrar');
  }

  testWidgets('HU04 criterion 1: with no active administrator, on the station '
      'network, the system user signs in and the app opens Cadastrar '
      'administrador', (tester) async {
    final auth = FakeAuthRepository(role: Role.system);

    await signInAsSystem(tester, auth: auth);

    expect(auth.attempts, [('', '241020261907')]);
    expect(auth.proofs, [same(proof)]);
    expect(find.byType(AdminRegistrationPage), findsOneWidget);
  });

  testWidgets('HU04 criteria 2 and 3: when the server refuses the password of '
      'the previous minute or an active administrator exists, the app shows '
      'the error', (tester) async {
    await signInAsSystem(
      tester,
      auth: FakeAuthRepository(failure: const InvalidCredentials()),
    );

    expect(find.text('Usuário ou senha incorretos.'), findsOneWidget);
    expect(find.byType(AdminRegistrationPage), findsNothing);
  });

  testWidgets('HU04 criterion 4: after the registration, the app shows the '
      'temporary password 123123 and then goes back to the sign-in', (
    tester,
  ) async {
    final auth = FakeAuthRepository(role: Role.system);
    final operators = FakeOperatorRepository();

    await signInAsSystem(tester, auth: auth, operators: operators);

    await tester.fill('Usuário', 'ana');
    await tester.fill('Nome', 'Ana Lima');
    await tester.fill('CPF', '529.982.247-25');
    await tester.tapButton('Cadastrar');

    expect(operators.created.single.role, Role.admin);
    expect(find.byType(TemporaryPasswordPage), findsOneWidget);
    expect(find.text('123123'), findsOneWidget);

    await tester.tapButton('Concluir');

    expect(find.byType(SignInPage), findsOneWidget);
    expect(auth.events, ['sign out', 'delete credential', 'clear cache']);
  });

  testWidgets('the system user leaves Cadastrar administrador from "Sair"', (
    tester,
  ) async {
    final auth = FakeAuthRepository(role: Role.system);
    await signInAsSystem(tester, auth: auth);

    await tester.tapButton('Sair');

    expect(find.byType(SignInPage), findsOneWidget);
    expect(auth.events, ['sign out', 'delete credential', 'clear cache']);
  });
}
