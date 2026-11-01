import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/access_fakes.dart';
import '../test/support/app_dependencies.dart';
import '../test/support/catalog_fakes.dart';
import '../test/support/operators_fakes.dart';
import '../test/support/sign_up_driver.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const proof = NetworkProof(nonce: 'nonce', signature: 'signature');

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('an attendant signs in on the station network with the '
      'temporary password, changes it and lands on Início (HU03 and HU05)', (
    tester,
  ) async {
    final auth = FakeAuthRepository(
      role: Role.attendant,
      temporaryPassword: true,
    );

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(
          authRepository: auth,
          stationNetworkVerifier: FakeStationNetworkVerifier(proof),
        ),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Operador'));
    await tester.pumpAndSettle();
    await tester.tapButton('Entrar como operador');
    await tester.fill('Usuário', 'bruno');
    await tester.fill('Senha', '123123');
    await tester.tapButton('Entrar');
    await tester.fill('Nova senha', '482915');
    await tester.fill('Confirmação', '482915');
    await tester.tapButton('Salvar');

    expect(auth.changedPasswords, ['482915']);
    expect(find.byType(AttendantTabBar), findsOneWidget);
  });

  testWidgets('a customer accepts the biometrics and then signs in with it '
      '(HU06)', (tester) async {
    final preferences = FakePreferencesRepository();
    final vault = FakeCredentialVault();

    Future<void> openSignIn() async {
      await tester.pumpWidget(
        withDependencies(
          fakeDependencies(
            preferencesRepository: preferences,
            credentialVault: vault,
            biometricAuthenticator: FakeBiometricAuthenticator(),
          ),
          ConectaApp(key: UniqueKey(), initialRoute: Routes.signIn),
        ),
      );
      await tester.pumpAndSettle();
    }

    await openSignIn();
    await tester.fill('CPF ou CNPJ', '529.982.247-25');
    await tester.fill('Senha', '482915');
    await tester.tapButton('Entrar');
    await tester.tap(find.text('Usar'));
    await tester.pumpAndSettle();

    expect(preferences.biometrics, BiometricPreference.enabled);
    expect(vault.login, isA<StoredLogin>());

    await openSignIn();
    await tester.tapButton('Entrar com Face ID');

    expect(find.byType(CustomerTabBar), findsOneWidget);
  });

  testWidgets('the administrator registers a fuel, a discount and a product, '
      'and the customer sees the totem and the store (HU16 to HU19)', (
    tester,
  ) async {
    final catalog = FakeCatalogRepository();
    final dependencies = fakeDependencies(
      catalogRepository: catalog,
      productImagePicker: FakeProductImagePicker(pickedImage),
    );

    await tester.pumpWidget(
      withDependencies(dependencies, const CupertinoApp(home: AdminTabBar())),
    );
    await openTab(tester, 'Totem');
    await tester.tap(find.bySemanticsLabel('Adicionar combustível'));
    await tester.pumpAndSettle();
    await tester.fill('Nome', 'Gasolina comum');
    await tester.fill('Preço por litro', '6,49');
    await tester.fill('Pontos por litro', '1');
    await tester.tapButton('Salvar');
    await openTab(tester, 'Loja');
    await tester.tap(find.text('Adicionar desconto'));
    await tester.pumpAndSettle();
    await tester.fill('Valor', '20');
    await tester.tap(find.text('Combustível'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gasolina comum').last);
    await tester.pumpAndSettle();
    await tester.fill('Litragem do marco', '200');
    await tester.fill('Validade em dias', '30');
    await tester.tapButton('Salvar');
    await tester.tap(find.text('Adicionar produto'));
    await tester.pumpAndSettle();
    await tester.tapButton('Escolher imagem');
    await tester.fill('Nome', 'Boné');
    await tester.fill('Preço', '30');
    await tester.fill('Custo em pontos', '250');
    await tester.tapButton('Salvar');

    expect(find.text(r'R$ 20,00 a cada 200,00 L'), findsOneWidget);
    expect(find.text('Boné'), findsOneWidget);

    await tester.pumpWidget(
      withDependencies(
        dependencies,
        const CupertinoApp(home: CustomerTabBar()),
      ),
    );
    await openTab(tester, 'Totem');

    expect(find.text(r'R$ 6,49'), findsOneWidget);

    await openTab(tester, 'Loja');

    expect(find.text('250,00 pontos'), findsOneWidget);
  });

  testWidgets('the administrator registers an attendant and sees the '
      'temporary password (HU20)', (tester) async {
    final operators = FakeOperatorRepository();

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(operatorRepository: operators),
        const CupertinoApp(home: AdminTabBar()),
      ),
    );
    await openTab(tester, 'Usuários');
    await tester.tap(find.bySemanticsLabel('Adicionar operador'));
    await tester.pumpAndSettle();
    await tester.fill('Usuário', 'bruno');
    await tester.fill('Nome', 'Bruno Reis');
    await tester.fill('CPF', '529.982.247-25');
    await tester.tapButton('Cadastrar');

    expect(operators.created.single.role, Role.attendant);
    expect(find.text('123123'), findsOneWidget);
  });
}
