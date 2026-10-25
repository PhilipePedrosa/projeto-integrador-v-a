import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/presentation/change_password_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/sign_up_driver.dart';

void main() {
  late FakeAuthRepository auth;

  Future<void> signInWithTemporaryPassword(WidgetTester tester) async {
    auth = FakeAuthRepository(role: Role.attendant, temporaryPassword: true);

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          stationNetworkVerifier: FakeStationNetworkVerifier(
            const NetworkProof(nonce: 'nonce', signature: 'signature'),
          ),
        ),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();
    await tester.tapButton('Entrar como operador');
    await tester.fill('Usuário', 'ana');
    await tester.fill('Senha', '123123');
    await tester.tapButton('Entrar');
  }

  Future<void> save(
    WidgetTester tester, {
    required String newPassword,
    required String confirmation,
  }) async {
    await tester.fill('Nova senha', newPassword);
    await tester.fill('Confirmação', confirmation);
    await tester.tapButton('Salvar');
  }

  testWidgets('HU05 criterion 1: after the sign-in with the temporary '
      'password, the app asks for the change before Início', (tester) async {
    await signInWithTemporaryPassword(tester);

    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(find.byType(AttendantTabBar), findsNothing);

    await save(tester, newPassword: '482915', confirmation: '482915');

    expect(auth.changedPasswords, ['482915']);
    expect(find.byType(AttendantTabBar), findsOneWidget);
  });

  testWidgets('HU05 criterion 2: the app refuses 123123 as the new password', (
    tester,
  ) async {
    await signInWithTemporaryPassword(tester);

    await save(tester, newPassword: '123123', confirmation: '123123');

    expect(find.text('A nova senha não pode ser 123123.'), findsOneWidget);
    expect(auth.changedPasswords, isEmpty);
    expect(find.byType(AttendantTabBar), findsNothing);
  });

  testWidgets('HU05 criterion 3: a different confirmation shows the error in '
      'the field', (tester) async {
    await signInWithTemporaryPassword(tester);

    await save(tester, newPassword: '482915', confirmation: '482916');

    expect(find.text('As senhas não conferem.'), findsOneWidget);
    expect(auth.changedPasswords, isEmpty);
  });

  test('a session with the temporary password opens on the change, and the '
      'others open on the home of the role', () {
    expect(
      routeAfterSignIn(
        const Session(
          userId: 'ana-1',
          role: Role.attendant,
          temporaryPassword: true,
        ),
      ),
      Routes.changePassword,
    );
    expect(
      routeAfterSignIn(const Session(userId: 'ana-1', role: Role.attendant)),
      Routes.attendantHome,
    );
  });
}
